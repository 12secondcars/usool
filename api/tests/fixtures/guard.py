"""What must never appear in a saved recording. Used by the recorder (before it writes) and by the repo scan test."""

import re

LEAK_PATTERNS: dict[str, re.Pattern[str]] = {
    "api_key parameter or field": re.compile(r"api[_-]?key", re.IGNORECASE),
    "key environment variable": re.compile(r"ISLAMICAPI_KEY"),
    "key= query parameter": re.compile(r"[?&;]key=", re.IGNORECASE),
    "bearer token": re.compile(r"bearer\s+[A-Za-z0-9._~+/=-]{16,}", re.IGNORECASE),
}

# Only a real recording's own marker would be wrong here: recordings never carry the mock's labels.
SYNTHETIC_MARKERS = ("_mock", "NOT A RECORDING", "SYNTHETIC TEST PAYLOAD")


def find_leaks(text: str) -> list[str]:
    return [name for name, pattern in LEAK_PATTERNS.items() if pattern.search(text)]


def find_synthetic(text: str) -> list[str]:
    return [marker for marker in SYNTHETIC_MARKERS if marker in text]
