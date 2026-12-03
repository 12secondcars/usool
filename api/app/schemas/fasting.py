import datetime as dt

from pydantic import Field

from app.schemas.common import DEFAULT_METHOD, Clock, Latitude, Longitude, Method, Strict, Wire


class FastingQuery(Strict):
    lat: Latitude
    lon: Longitude
    method: Method = DEFAULT_METHOD
    date: dt.date | None = Field(
        default=None, description="The device's civil date. Defaults to today in UTC, which can be a day off."
    )


class FastingResponse(Wire):
    date: dt.date = Field(description="The date these times are for.")
    suhur_ends: Clock
    iftar: Clock
    length_minutes: int
