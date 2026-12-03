"""The numbers CT-2 expects. They live here and in the tests only, never in app code (backlog G0-30).

PHASE is "G1" now that lessons 1.1 and 1.2 and the 12 check-ins have landed (G1-29, G1-30).
"""

from __future__ import annotations

from dataclasses import dataclass

PHASE = "G1"

STAGES = 7
LESSON_SLOTS = 49
ESSENTIAL = 12
WORDS = {"iman": 16, "islam": 25, "ihsan": 17}
NAMES = 99
TOUR_PROFILES = 3
TOUR_STOPS = 8
PRAYER_STEPS = ("3.5", 12)
WUDU_STEPS = ("3.3", 9)
CHECK_IN_QUESTIONS = 3


@dataclass(frozen=True)
class Phase:
    extracted: int
    pending: tuple[str, ...]
    check_ins: int


BY_PHASE = {
    "G0": Phase(extracted=47, pending=("1.1", "1.2"), check_ins=1),
    "G1": Phase(extracted=49, pending=(), check_ins=12),
}
