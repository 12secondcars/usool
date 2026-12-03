from typing import Literal

from pydantic import Field

from app.schemas.common import Strict, Wire

MAX_MESSAGE_LENGTH = 1000
# The shapes the content pack uses: lesson "3.4" (stage.lesson), block "b12", versions like "0.1.0". Written as
# [0-9], not \d, so other scripts' digits are refused.
LESSON_ID = r"^[0-9]{1,2}\.[0-9]{1,2}$"
BLOCK_ID = r"^b[0-9]{1,4}$"
VERSION = r"^[0-9]+(\.[0-9]+){0,3}(-[0-9A-Za-z.]+)?$"


class ReportContentRequest(Strict):
    """Exactly these five fields. No user id, no device id, no IP: nothing identifies the sender."""

    lesson_id: str = Field(alias="lessonId", min_length=1, max_length=32, pattern=LESSON_ID)
    block_id: str = Field(alias="blockId", min_length=1, max_length=64, pattern=BLOCK_ID)
    content_version: str = Field(alias="contentVersion", min_length=1, max_length=32, pattern=VERSION)
    message: str = Field(min_length=1, max_length=MAX_MESSAGE_LENGTH)
    app_version: str = Field(alias="appVersion", min_length=1, max_length=32, pattern=VERSION)


class ReportContentResponse(Wire):
    status: Literal["received"]
