from typing import Literal

from pydantic import Field

from app.schemas.common import Strict, Wire

MAX_MESSAGE_LENGTH = 1000


class ReportContentRequest(Strict):
    """Exactly these five fields. No user id, no device id, no IP: nothing identifies the sender."""

    lesson_id: str = Field(alias="lessonId", min_length=1, max_length=32)
    block_id: str = Field(alias="blockId", min_length=1, max_length=64)
    content_version: str = Field(alias="contentVersion", min_length=1, max_length=32)
    message: str = Field(min_length=1, max_length=MAX_MESSAGE_LENGTH)
    app_version: str = Field(alias="appVersion", min_length=1, max_length=32)


class ReportContentResponse(Wire):
    status: Literal["received"]
