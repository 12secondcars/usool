import datetime as dt
from enum import IntEnum

from pydantic import Field

from app.schemas.common import DEFAULT_METHOD, Clock, Latitude, Longitude, Method, Strict, Wire


class School(IntEnum):
    STANDARD = 1
    HANAFI = 2


class PrayerTimesQuery(Strict):
    lat: Latitude
    lon: Longitude
    from_: dt.date | None = Field(default=None, alias="from", description="First local date. Defaults to today.")
    days: int = Field(default=1, ge=1, le=30)
    method: Method = DEFAULT_METHOD
    school: School = Field(default=School.STANDARD, description="1 standard ʿAsr, 2 Hanafi ʿAsr.")


class TimeSpan(Wire):
    start: Clock
    end: Clock


class AvoidTimes(Wire):
    """Times to avoid voluntary prayer."""

    sunrise: TimeSpan
    before_noon: TimeSpan
    sunset: TimeSpan


class HijriDate(Wire):
    day: int
    month: int
    month_name: str
    year: int


class PrayerDay(Wire):
    date: dt.date
    fajr: Clock
    sunrise: Clock
    zuhr: Clock
    asr: Clock
    maghrib: Clock
    isha: Clock
    hijri: HijriDate
    avoid: AvoidTimes


class PrayerTimesResponse(Wire):
    days: list[PrayerDay]
