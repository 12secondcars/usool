# Usool API. Build context is `api/`:  docker build -t usool-api api
#
# No secrets in the image. At run time the host provides, in its environment:
#   ISLAMICAPI_KEY   the islamicapi.com key
#   DATABASE_URL     Postgres as the `usool_api` role (never the service role)
#   SENTRY_DSN       optional; Sentry stays off without it
#   FORWARDED_ALLOW_IPS  the host's proxy addresses, so the per-IP rate limit sees the caller and not the proxy
#   PORT             optional, default 8000
# The mock upstream and the tests are not copied in, so this image cannot be started in mock mode by accident.

FROM python:3.13-slim AS build
COPY --from=ghcr.io/astral-sh/uv:0.13.10 /uv /usr/local/bin/uv
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /srv
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

FROM python:3.13-slim
RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin usool
WORKDIR /srv
COPY --from=build /srv/.venv /srv/.venv
COPY app ./app
ENV PATH="/srv/.venv/bin:$PATH" PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
USER 10001
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD ["python", "-c", "import os, urllib.request; urllib.request.urlopen('http://127.0.0.1:' + os.environ.get('PORT', '8000') + '/health', timeout=2)"]
# --no-access-log: uvicorn's own access line carries the client address; the app logs method, path and status only.
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --proxy-headers --no-access-log"]
