"""SYNTHETIC payloads for tests and `make api`, built in code. They are NOT recordings.

Every value here is a placeholder. Times are arbitrary but plausible, and the names, duaʿs and months are obvious
fakes (`TEST-NAME-1`), because religious text is never authored by us. Real data comes only from Josh's recording
(`api/tests/fixtures/record.py`, H-08). The mock labels everything it serves from here with
`X-Usool-Mock: synthetic` and a `_mock` key in the body so it can never be mistaken for a recording.
"""

import datetime as dt
from typing import Any

SYNTHETIC_LABEL = "SYNTHETIC TEST PAYLOAD. NOT A RECORDING. NOT REAL PRAYER TIMES."

# Nisab currencies the synthetic mock "supports" (lower case, as the real endpoint expects). Others get a 400.
SYNTHETIC_CURRENCIES = frozenset({"usd", "cad", "gbp", "eur"})
SYNTHETIC_UPDATED_AT = "2026-11-29T12:00:00+00:00"


def prayer_time(date: dt.date, school: int = 1) -> dict[str, Any]:
    """One day. Standard and Hanafi differ only in ʿAsr, so tests can see the school reach the upstream."""
    asr = "15:30" if school == 1 else "16:10"
    return {
        "_mock": SYNTHETIC_LABEL,
        "code": 200,
        "status": "success",
        "data": {
            "times": {
                "Fajr": "05:00",
                "Sunrise": "06:30",
                "Dhuhr": "12:00",
                "Asr": asr,
                "Sunset": "17:30",
                "Maghrib": "17:30",
                "Isha": "19:00",
                "Imsak": "04:50",
            },
            "date": {
                "readable": "TEST-DATE",
                "hijri": {
                    "date": "1448-01-01",
                    "day": "1",
                    "month": {"number": 1, "en": "TEST-MONTH-1", "ar": "TEST-ARABIC-1", "days": 30},
                    "year": "1448",
                },
                "gregorian": {"date": date.isoformat()},
            },
            "prohibited_times": {
                "sunrise": {"start": "06:30", "end": "06:45"},
                "noon": {"start": "11:50", "end": "12:00"},
                "sunset": {"start": "17:15", "end": "17:30"},
            },
        },
    }


def fasting(date: dt.date) -> dict[str, Any]:
    return {
        "_mock": SYNTHETIC_LABEL,
        "code": 200,
        "status": "success",
        "range": "day",
        "data": {
            "fasting": [
                {
                    "date": date.isoformat(),
                    "hijri": "01-01-1448",
                    "time": {"sahur": "4:50 AM", "iftar": "5:30 PM", "duration": "12 hours 40 minutes"},
                }
            ]
        },
    }


def nisab(currency: str) -> dict[str, Any]:
    return {
        "_mock": SYNTHETIC_LABEL,
        "code": 200,
        "status": "success",
        "calculation_standard": "common",
        "currency": currency.lower(),
        "weight_unit": "g",
        "updated_at": SYNTHETIC_UPDATED_AT,
        "data": {
            "nisab_thresholds": {
                "gold": {"weight": 85, "unit_price": 100.5, "nisab_amount": 8542.5},
                "silver": {"weight": 595, "unit_price": 1.25, "nisab_amount": 743.75},
            },
            "zakat_rate": "TEST-RATE",
            "notes": "TEST-NOTES",
        },
    }


def asma_ul_husna(language: str) -> dict[str, Any]:
    return {
        "_mock": SYNTHETIC_LABEL,
        "code": 200,
        "status": "success",
        "data": {
            "names": [
                {
                    "number": 1,
                    "name": "TEST-ARABIC-1",
                    "transliteration": "TEST-NAME-1",
                    "translation": "TEST-TRANSLATION-1",
                    "meaning": "TEST-MEANING-1",
                }
            ],
            "total": 1,
            "language": language,
            "language_code": language,
        },
    }


def dua(dua_id: int) -> dict[str, Any]:
    return {
        "dua_id": dua_id,
        "title": f"TEST-DUA-{dua_id}",
        "arabic": "TEST-ARABIC-1",
        "transliteration": "TEST-TRANSLITERATION-1",
        "translation": "TEST-TRANSLATION-1",
        "reference": "TEST-REFERENCE-1",
    }


def dua_response(dua_id: int | None) -> dict[str, Any]:
    """One entry when an id is asked for, otherwise a list of two."""
    data: Any = dua(dua_id) if dua_id is not None else [dua(1), dua(2)]
    return {"_mock": SYNTHETIC_LABEL, "status": "success", "message": "TEST", "data": data}


def error(code: int, message: str) -> dict[str, Any]:
    return {"_mock": SYNTHETIC_LABEL, "code": code, "status": "error", "message": message}
