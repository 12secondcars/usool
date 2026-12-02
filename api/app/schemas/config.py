from app.schemas.common import Strict, Wire


class ConfigQuery(Strict):
    """GET /config takes no parameters."""


class ConfigResponse(Wire):
    min_supported_version: str
    content_version: str
    kill_switches: dict[str, bool]
