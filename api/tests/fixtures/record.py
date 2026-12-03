"""Records islamicapi.com responses as test fixtures. RUN BY JOSH ONLY, with the key in his own shell (H-08).

    cd api
    read -rs ISLAMICAPI_KEY && export ISLAMICAPI_KEY   # type it, press Return: nothing is echoed or kept in history
    uv run python -m tests.fixtures.record

The key is read from the environment, never from an argument or a file, and never printed. Saved files hold the
request without the key and the response with any trace of the key scrubbed out. Progress lines name the city and
date, never coordinates. Anything that fails is listed at the end and the exit code is 1; recordings that arrive
but do not match our Pydantic models are still saved (they are the truth) and listed as problems.

Covers QA section 4.5: the 21 cities, the date set (29 Nov 2026, the 2027 solstices and equinox, a Ramadan day, both
2027 DST changes for North American and European cities), ISNA (2) for North America and Muslim World League (3)
elsewhere, both ʿAsr schools; plus fasting, nisab, asma-ul-husna and the duʿaʾ entries the content tools read.
"""

import argparse
import datetime as dt
import json
import os
import re
import sys
import time
from collections.abc import Callable, Sequence
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Literal

import httpx
from pydantic import BaseModel, ValidationError

from app.upstream import client as endpoints
from app.upstream.models import (
    AsmaUlHusnaResponse,
    DuaListResponse,
    DuaOneResponse,
    FastingResponse,
    NisabResponse,
    PrayerTimeResponse,
)
from mock_upstream.fixtures import DEFAULT_FIXTURE_DIR, fixture_filename
from tests.fixtures.guard import find_leaks

ASMA = "/api/v1/asma-ul-husna/"
DUA = "/api/v1/dua/"
BASE_URL = "https://islamicapi.com"
ISNA, MWL = 2, 3
EXIT_PROBLEMS, EXIT_NO_KEY = 1, 2
_KEY_FIELD = re.compile(r"(?i)api[_-]?key")
_KEY_PARAM = re.compile(r"(?i)[?&;]?api[_-]?key=[^&\s\"']*")

Region = Literal["north-america", "europe", "elsewhere"]


@dataclass(frozen=True)
class City:
    name: str
    lat: str
    lon: str
    region: Region

    @property
    def coordinates(self) -> tuple[str, str]:
        return (self.lat, self.lon)


def _cities(*rows: tuple[str, str, str, Region]) -> dict[str, City]:
    return {name: City(name, lat, lon, region) for name, lat, lon, region in rows}


# Coordinates rounded to 2 dp, exactly what the app would send. Geography only; nothing religious.
CITIES = _cities(
    ("Toronto", "43.65", "-79.38", "north-america"),
    ("Montreal", "45.50", "-73.57", "north-america"),
    ("Vancouver", "49.28", "-123.12", "north-america"),
    ("Edmonton", "53.55", "-113.49", "north-america"),
    ("Halifax", "44.65", "-63.57", "north-america"),
    ("Iqaluit", "63.75", "-68.52", "north-america"),
    ("New York", "40.71", "-74.01", "north-america"),
    ("Chicago", "41.88", "-87.63", "north-america"),
    ("Houston", "29.76", "-95.37", "north-america"),
    ("London", "51.51", "-0.13", "europe"),
    ("Birmingham", "52.49", "-1.89", "europe"),
    ("Paris", "48.86", "2.35", "europe"),
    ("Istanbul", "41.01", "28.98", "elsewhere"),  # no DST since 2016
    ("Cairo", "30.04", "31.24", "elsewhere"),
    ("Riyadh", "24.71", "46.68", "elsewhere"),
    ("Makkah", "21.39", "39.86", "elsewhere"),
    ("Jakarta", "-6.21", "106.85", "elsewhere"),
    ("Kuala Lumpur", "3.14", "101.69", "elsewhere"),
    ("Sydney", "-33.87", "151.21", "elsewhere"),
    ("Cape Town", "-33.92", "18.42", "elsewhere"),
    ("Lagos", "6.52", "3.38", "elsewhere"),
)

BASE_DATES = [dt.date(2026, 11, 29), dt.date(2027, 3, 21), dt.date(2027, 6, 21), dt.date(2027, 12, 21),
              dt.date(2027, 2, 20)]  # fmt: skip
CURRENCIES = ("usd", "cad", "gbp", "eur")
PLAN_GROUPS = ("prayer", "fasting", "nisab", "asma", "dua")


def _nth_sunday(year: int, month: int, n: int) -> dt.date:
    first = dt.date(year, month, 1)
    return first + dt.timedelta(days=(6 - first.weekday()) % 7 + 7 * (n - 1))


def first_sunday(year: int, month: int) -> dt.date:
    return _nth_sunday(year, month, 1)


def second_sunday(year: int, month: int) -> dt.date:
    return _nth_sunday(year, month, 2)


def last_sunday(year: int, month: int) -> dt.date:
    last = (dt.date(year + month // 12, month % 12 + 1, 1)) - dt.timedelta(days=1)
    return last - dt.timedelta(days=(last.weekday() + 1) % 7)


def dst_dates(region: Region) -> list[dt.date]:
    """The 2027 clock-change days. North America: 2nd Sunday of March, 1st Sunday of November. Europe: last Sundays."""
    if region == "north-america":
        return [second_sunday(2027, 3), first_sunday(2027, 11)]
    if region == "europe":
        return [last_sunday(2027, 3), last_sunday(2027, 10)]
    return []


@dataclass(frozen=True)
class Request:
    path: str
    params: dict[str, str]
    label: str = ""


def build_plan(only: Sequence[str] = PLAN_GROUPS) -> list[Request]:
    plan: list[Request] = []
    if "prayer" in only:
        for city in CITIES.values():
            method = ISNA if city.region == "north-america" else MWL
            for date in [*BASE_DATES, *dst_dates(city.region)]:
                for school in (1, 2):
                    params = {"lat": city.lat, "lon": city.lon, "date": date.isoformat(), "method": str(method),
                              "school": str(school)}  # fmt: skip
                    plan.append(
                        Request(endpoints.PRAYER_TIME, params, f"prayer {city.name} {date} m{method} s{school}")
                    )
    if "fasting" in only:
        toronto = CITIES["Toronto"]
        for date in (dt.date(2026, 11, 29), dt.date(2027, 2, 20)):
            params = {"lat": toronto.lat, "lon": toronto.lon, "date": date.isoformat(), "method": str(ISNA)}
            plan.append(Request(endpoints.FASTING, params, f"fasting Toronto {date}"))
    if "nisab" in only:
        for currency in CURRENCIES:
            plan.append(
                Request(
                    endpoints.ZAKAT_NISAB,
                    {"standard": "common", "currency": currency, "unit": "g"},
                    f"nisab {currency}",
                )  # fmt: skip
            )
    if "asma" in only:
        plan.append(Request(ASMA, {"language": "en"}, "asma-ul-husna en"))
    if "dua" in only:
        plan.append(Request(DUA, {"type": "translation", "lang": "en"}, "dua all (en)"))
        plan.append(Request(DUA, {"type": "translation", "lang": "en", "dua_id": "170"}, "dua 170 (en)"))
    return plan


def model_for(request: Request) -> type[BaseModel]:
    if request.path == endpoints.PRAYER_TIME:
        return PrayerTimeResponse
    if request.path == endpoints.FASTING:
        return FastingResponse
    if request.path == endpoints.ZAKAT_NISAB:
        return NisabResponse
    if request.path == ASMA:
        return AsmaUlHusnaResponse
    return DuaOneResponse if "dua_id" in request.params else DuaListResponse


def scrub(value: Any, key: str) -> Any:
    """Remove the key, `api_key` parameters and fields from any depth of JSON."""
    if isinstance(value, dict):
        return {k: scrub(v, key) for k, v in value.items() if not _KEY_FIELD.fullmatch(str(k))}
    if isinstance(value, list):
        return [scrub(v, key) for v in value]
    if isinstance(value, str):
        text = _KEY_PARAM.sub("", value).replace(key, "REDACTED")
        return _KEY_FIELD.sub("REDACTED", text)
    return value


@dataclass
class Summary:
    saved: int = 0
    problems: list[str] = field(default_factory=list)


def record(
    http: httpx.Client,
    key: str,
    plan: Sequence[Request],
    out_dir: Path,
    *,
    throttle_s: float,
    sleep: Callable[[float], None] = time.sleep,
) -> Summary:
    """Fetch each request, validate against the models, scrub, and save. Messages never include URLs or values."""
    summary = Summary()
    out_dir.mkdir(parents=True, exist_ok=True)
    for index, request in enumerate(plan, start=1):
        label = request.label or f"{request.path} #{index}"
        status = _record_one(http, key, request, label, out_dir, summary)
        print(f"[{index}/{len(plan)}] {label}: {status}")
        if index < len(plan):
            sleep(throttle_s)
    return summary


def _record_one(http: httpx.Client, key: str, request: Request, label: str, out_dir: Path, summary: Summary) -> str:
    try:
        response = http.get(request.path, params={**request.params, "api_key": key})
    except httpx.HTTPError:
        return _problem(summary, label, "network error")
    if response.status_code != httpx.codes.OK:
        return _problem(summary, label, f"HTTP {response.status_code}, not saved")
    try:
        body = scrub(response.json(), key)
    except ValueError:
        return _problem(summary, label, "not JSON, not saved")
    wrapper = {"request": {"path": request.path, "params": request.params}, "response": body}
    text = json.dumps(wrapper, indent=2, sort_keys=True, ensure_ascii=False) + "\n"
    if find_leaks(text) or key in text:
        return _problem(summary, label, "still looked like it held a key after scrubbing, not saved")
    (out_dir / fixture_filename(request.path, request.params)).write_text(text)
    summary.saved += 1
    try:
        model_for(request).model_validate(body)
    except ValidationError as error:
        return _problem(summary, label, f"saved, but {error.error_count()} fields do not match our model", saved=True)
    return "saved"


def _problem(summary: Summary, label: str, what: str, *, saved: bool = False) -> str:
    summary.problems.append(f"{label}: {what}")
    return "saved with a problem" if saved else what


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, default=DEFAULT_FIXTURE_DIR, help="where to write the recordings")
    parser.add_argument("--only", choices=PLAN_GROUPS, action="append", help="record only these groups")
    parser.add_argument("--throttle", type=float, default=0.5, help="seconds between requests (default 0.5)")
    parser.add_argument("--dry-run", action="store_true", help="list how many requests would be made; no key needed")
    args = parser.parse_args(argv)

    plan = build_plan(args.only or PLAN_GROUPS)
    if args.dry_run:
        print(f"{len(plan)} requests would be made to {BASE_URL} and saved under {args.out}")
        return 0
    key = os.environ.get("ISLAMICAPI_KEY")
    if not key:
        print("Set ISLAMICAPI_KEY in your shell first (never as an argument), then run this again.", file=sys.stderr)
        return EXIT_NO_KEY
    with httpx.Client(base_url=BASE_URL, timeout=30.0, headers={"User-Agent": "usool-fixture-recorder"}) as http:
        summary = record(http, key, plan, args.out, throttle_s=args.throttle)
    print(f"saved {summary.saved} of {len(plan)}; {len(summary.problems)} problems")
    for problem in summary.problems:
        print(f"  problem: {problem}")
    return EXIT_PROBLEMS if summary.problems else 0


if __name__ == "__main__":
    sys.exit(main())
