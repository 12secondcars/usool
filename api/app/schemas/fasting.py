from app.schemas.common import DEFAULT_METHOD, Clock, Latitude, Longitude, Method, Strict, Wire


class FastingQuery(Strict):
    lat: Latitude
    lon: Longitude
    method: Method = DEFAULT_METHOD


class FastingResponse(Wire):
    suhur_ends: Clock
    iftar: Clock
    length_minutes: int
