"""Pydantic models for every islamicapi.com payload we read (docs at islamicapi.com/doc, checked 2 Dec 2026).

Rules: fields we use are required and typed, so a changed shape fails validation and becomes a 502. Fields we do
not use are ignored (`extra="ignore"`), never passed on. Where the published docs disagree with themselves
(24 hour or 12 hour clocks), the parser accepts exactly those two forms and nothing else.
"""

import datetime as dt
import re
from typing import Annotated, Literal

from pydantic import AfterValidator, BaseModel, BeforeValidator, ConfigDict, Field

_CLOCK = re.compile(r"^\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])?\s*$")
_DURATION = re.compile(r"^\s*(?:(\d+)\s*hours?)?\s*(?:(\d+)\s*minutes?)?\s*$")
_MAX_HOUR_12 = 12
_MAX_HOUR_24 = 23
_MAX_MINUTE = 59


def to_clock(raw: str) -> str:
    """'03:48', '3:48', '4:04 AM' or '6:53 PM' to 'HH:MM' on a 24 hour clock. Anything else is an error."""
    match = _CLOCK.match(raw)
    if match is None:
        msg = "not a clock time"
        raise ValueError(msg)
    hour, minute, meridiem = int(match[1]), int(match[2]), match[3]
    if minute > _MAX_MINUTE:
        msg = "clock minute out of range"
        raise ValueError(msg)
    if meridiem is None:
        if hour > _MAX_HOUR_24:
            msg = "clock hour out of range"
            raise ValueError(msg)
    else:
        if not 1 <= hour <= _MAX_HOUR_12:
            msg = "clock hour out of range"
            raise ValueError(msg)
        hour = hour % 12 + (12 if meridiem.lower() == "pm" else 0)
    return f"{hour:02d}:{minute:02d}"


def to_minutes(raw: str) -> int:
    """'14 hours 49 minutes' to 889. Anything else is an error."""
    match = _DURATION.match(raw)
    if match is None or (match[1] is None and match[2] is None):
        msg = "not a duration"
        raise ValueError(msg)
    return int(match[1] or 0) * 60 + int(match[2] or 0)


UpstreamClock = Annotated[str, AfterValidator(to_clock)]
UpstreamMinutes = Annotated[int, BeforeValidator(to_minutes)]


class Upstream(BaseModel):
    model_config = ConfigDict(extra="ignore")


class Envelope(Upstream):
    code: int
    status: Literal["success"]


# --- /api/v1/prayer-time/ ------------------------------------------------------------------------------------


class PrayerTimes(Upstream):
    fajr: UpstreamClock = Field(alias="Fajr")
    sunrise: UpstreamClock = Field(alias="Sunrise")
    dhuhr: UpstreamClock = Field(alias="Dhuhr")
    asr: UpstreamClock = Field(alias="Asr")
    maghrib: UpstreamClock = Field(alias="Maghrib")
    isha: UpstreamClock = Field(alias="Isha")


class HijriMonth(Upstream):
    number: int = Field(ge=1, le=12)
    en: str = Field(min_length=1)


class HijriDay(Upstream):
    day: int = Field(ge=1, le=30)
    month: HijriMonth
    year: int = Field(ge=1)


class GregorianDay(Upstream):
    date: dt.date


class PrayerDateBlock(Upstream):
    hijri: HijriDay
    gregorian: GregorianDay


class UpstreamSpan(Upstream):
    start: UpstreamClock
    end: UpstreamClock


class ProhibitedTimes(Upstream):
    sunrise: UpstreamSpan
    noon: UpstreamSpan
    sunset: UpstreamSpan


class PrayerTimeData(Upstream):
    times: PrayerTimes
    date: PrayerDateBlock
    prohibited_times: ProhibitedTimes


class PrayerTimeResponse(Envelope):
    data: PrayerTimeData


# --- /api/v1/fasting/ ----------------------------------------------------------------------------------------


class FastingTime(Upstream):
    sahur: UpstreamClock
    iftar: UpstreamClock
    duration: UpstreamMinutes


class FastingDay(Upstream):
    date: dt.date
    time: FastingTime


class FastingData(Upstream):
    fasting: list[FastingDay]


class FastingResponse(Envelope):
    data: FastingData


# --- /api/v1/zakat-nisab/ ------------------------------------------------------------------------------------


class MetalThreshold(Upstream):
    weight: float = Field(gt=0)
    unit_price: float = Field(gt=0)
    nisab_amount: float = Field(gt=0)


class NisabThresholds(Upstream):
    gold: MetalThreshold
    silver: MetalThreshold


class NisabData(Upstream):
    nisab_thresholds: NisabThresholds


class NisabResponse(Envelope):
    currency: str = Field(min_length=3, max_length=3)
    weight_unit: str
    updated_at: dt.datetime
    data: NisabData


# --- Build time only: read by the fixture recorder (and later the content tools), never by a route -----------


class AsmaName(Upstream):
    number: int
    name: str
    transliteration: str
    translation: str
    meaning: str


class AsmaData(Upstream):
    names: list[AsmaName]
    total: int
    language_code: str


class AsmaUlHusnaResponse(Envelope):
    data: AsmaData


class DuaItem(Upstream):
    dua_id: int
    title: str
    arabic: str
    transliteration: str
    translation: str
    reference: str


class DuaListResponse(Upstream):
    status: Literal["success"]
    data: list[DuaItem]


class DuaOneResponse(Upstream):
    status: Literal["success"]
    data: DuaItem
