"""Which prototype frame holds which lesson or screen (backlog §0), and the facts Content Spec §1.1 states."""

from __future__ import annotations

LESSON_FRAMES: dict[str, str] = {
    "1.3": "Lesson",
    "1.4": "Schools",
    **{f"2.{i}": f"Belief{i}" for i in range(1, 9)},
    "3.1": "Worship1",
    "3.2": "Worship2",
    "3.3": "Wudu",
    "3.4": "Worship4",
    "3.5": "Prayer",
    "3.6": "PrayerMore",
    "3.7": "Times",
    "3.8": "Worship8",
    "3.9": "Zakat",
    **{f"3.{i}": f"Worship{i}" for i in range(10, 14)},
    **{f"4.{i}": f"Heart{i}" for i in range(1, 6)},
    **{f"5.{i}": f"Prophet{i}" for i in range(1, 5)},
    **{f"5.{i + 4}": f"Quran{i}" for i in range(1, 4)},
    **{f"6.{i}": f"Year{i}" for i in range(1, 5)},
    **{f"7.{i}": f"Life{i}" for i in range(1, 9)},
}

FRAME_LESSONS: dict[str, str] = {frame: lesson for lesson, frame in LESSON_FRAMES.items()}

# Lessons with no prototype frame (Content Spec §4): written in docs/09, extracted in G1-29.
PENDING_LESSONS: dict[str, str] = {
    "1.1": "Advice for the journey",
    "1.2": "The human story",
}

# Content Spec §1.1: the template column (every other lesson is an article).
TEMPLATES: dict[str, str] = {
    "1.4": "schools",
    "3.3": "guide",
    "3.4": "guide",
    "3.5": "prayerSteps",
    "3.6": "prayerReference",
    "3.7": "prayerTimes",
    "3.9": "zakat",
}

# Content Spec §1.1: read times for lessons whose frame shows none ("est." in the table).
MINUTES_WITHOUT_FRAME_VALUE: dict[str, int] = {"3.3": 6, "3.5": 12, "3.6": 10, "3.7": 6, "3.9": 6}

SCREEN_ROUTES: dict[str, str] = {
    "Path": "path",
    "Home": "today",
    "Words": "words",
    "Names": "names",
    "NamesMore": "names",
    "Heart": "heart",
    "Circle": "circle",
    "Qibla": "qiblah",
    "Quiz": "checkIn:1.3",
    "SchoolsCompare": "schoolsCompare:1",
    "SchoolsCompare2": "schoolsCompare:2",
    "Times": "prayer",
}

ALL_FRAMES = sorted(
    [
        "Belief1",
        "Belief2",
        "Belief3",
        "Belief4",
        "Belief5",
        "Belief6",
        "Belief7",
        "Belief8",
        "Circle",
        "Heart",
        "Heart1",
        "Heart2",
        "Heart3",
        "Heart4",
        "Heart5",
        "Home",
        "Lesson",
        "Life1",
        "Life2",
        "Life3",
        "Life4",
        "Life5",
        "Life6",
        "Life7",
        "Life8",
        "Main",
        "Names",
        "NamesMore",
        "Path",
        "Prayer",
        "PrayerMore",
        "Prophet1",
        "Prophet2",
        "Prophet3",
        "Prophet4",
        "Qibla",
        "Quiz",
        "Quran1",
        "Quran2",
        "Quran3",
        "Schools",
        "SchoolsCompare",
        "SchoolsCompare2",
        "Splash",
        "Times",
        "Tour",
        "TourBody",
        "TourMonths",
        "TourRefresh",
        "Words",
        "Worship1",
        "Worship10",
        "Worship11",
        "Worship12",
        "Worship13",
        "Worship2",
        "Worship4",
        "Worship8",
        "Wudu",
        "Year1",
        "Year2",
        "Year3",
        "Year4",
        "Zakat",
    ]
)


def route(href: str) -> str:
    """App route for a prototype link (``Belief2.dc.html`` -> ``lesson:2.2``)."""
    frame = href.removesuffix(".dc.html")
    if frame in SCREEN_ROUTES:
        return SCREEN_ROUTES[frame]
    if frame in FRAME_LESSONS:
        return f"lesson:{FRAME_LESSONS[frame]}"
    return f"frame:{frame}"
