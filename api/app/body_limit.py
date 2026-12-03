"""Rejects request bodies over a fixed size before a route can read them (API-7).

Pure ASGI so it can answer 413 without buffering: it trusts `Content-Length` to refuse early, and counts bytes as
they arrive for chunked bodies that carry none.
"""

import contextlib

from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Message, Receive, Scope, Send

MAX_BODY_BYTES = 8 * 1024
_TOO_LARGE = {"detail": "The request body is larger than 8 KB."}
_BAD_LENGTH = {"detail": "Invalid Content-Length."}


class _BodyTooLargeError(Exception):
    pass


class BodySizeLimitMiddleware:
    def __init__(self, app: ASGIApp, max_bytes: int = MAX_BODY_BYTES) -> None:
        self.app = app
        self.max_bytes = max_bytes

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return
        declared = dict(scope["headers"]).get(b"content-length")
        if declared is not None:
            try:
                too_big = int(declared) > self.max_bytes
            except ValueError:
                await JSONResponse(_BAD_LENGTH, status_code=400)(scope, receive, send)
                return
            if too_big:
                await JSONResponse(_TOO_LARGE, status_code=413)(scope, receive, send)
                return

        seen = 0
        exceeded = False
        answered = False

        async def refuse() -> None:
            nonlocal answered
            if not answered:
                answered = True
                await JSONResponse(_TOO_LARGE, status_code=413)(scope, receive, send)

        async def counted_receive() -> Message:
            nonlocal seen, exceeded
            message = await receive()
            if message["type"] == "http.request":
                seen += len(message.get("body", b""))
                if seen > self.max_bytes:
                    exceeded = True
                    raise _BodyTooLargeError
            return message

        async def guarded_send(message: Message) -> None:
            # FastAPI turns a failed body read into its own 400. Once we have cut the body off, that answer is
            # replaced by the 413 that says what actually happened.
            if exceeded:
                await refuse()
                return
            await send(message)

        with contextlib.suppress(_BodyTooLargeError):
            await self.app(scope, counted_receive, guarded_send)
        if exceeded:
            await refuse()
