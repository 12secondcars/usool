"""Pin the Quran Uthmani snapshot (G0-29). Run by hand, once, after Josh approves the download (H-16).

    cd tools && uv run python -m build_content.fetch_quran --approved-h16

Downloads only the surahs the content cites, from the Noble Quran Encyclopedia API
(https://quranenc.com/api/v1/translation/sura/{key}/{n}, the ``arabic_text`` field of each aya), writes
``content/sources/quran-uthmani.json`` and records its SHA-256 in ``content/sources/SOURCES.md``. Every build
checks that hash (``quran.load_snapshot``). This script never runs in CI and never from a test: the tests pass a
fake ``fetch``.
"""

from __future__ import annotations

import argparse
import http.client
import json
import os
import sys
import urllib.parse
from collections.abc import Callable
from pathlib import Path

from pydantic import BaseModel, ConfigDict, ValidationError

from .cli import REPO
from .quran import (
    SECTION_END,
    SECTION_START,
    SNAPSHOT_FILE,
    SOURCES_FILE,
    QuranSnapshot,
    refs_in_text,
    sha256_of,
)

HOST = "quranenc.com"
API = "https://quranenc.com/api/v1/translation/sura/{key}/{sura}"
# Any translation key returns the same ``arabic_text``; the key only picks the (unused) translation column.
TRANSLATION_KEY = "english_saheeh"
SOURCE = "Noble Quran Encyclopedia (quranenc.com), Uthmani text, the arabic_text field of each aya"
TIMEOUT_SECONDS = 30

Fetch = Callable[[str], bytes]


class FetchError(ValueError):
    pass


class _Aya(BaseModel):
    model_config = ConfigDict(extra="ignore")
    sura: str
    aya: str
    arabic_text: str


class _Surah(BaseModel):
    model_config = ConfigDict(extra="ignore")
    result: list[_Aya]


def http_fetch(url: str) -> bytes:
    """GET over HTTPS to quranenc.com only (http.client, so no other scheme or host can be reached)."""
    parts = urllib.parse.urlsplit(url)
    if parts.scheme != "https" or parts.hostname != HOST:
        raise FetchError(f"refusing to fetch {url}")
    connection = http.client.HTTPSConnection(HOST, timeout=TIMEOUT_SECONDS)
    try:
        connection.request("GET", parts.path, headers={"User-Agent": "usool-content-build"})
        response = connection.getresponse()
        if response.status != 200:
            raise FetchError(f"{url}: HTTP {response.status}")
        return response.read()
    finally:
        connection.close()


def fetch_surah(sura: int, fetch: Fetch) -> dict[int, str]:
    """One surah as {aya number: Arabic}. The response is validated; nothing is guessed or filled in."""
    try:
        parsed = _Surah.model_validate(json.loads(fetch(API.format(key=TRANSLATION_KEY, sura=sura))))
    except (ValidationError, ValueError) as error:
        raise FetchError(f"surah {sura}: unexpected response: {str(error).splitlines()[0]}") from error
    if not parsed.result:
        raise FetchError(f"surah {sura}: no ayas returned")
    ayas: dict[int, str] = {}
    for item in parsed.result:
        if item.sura != str(sura):
            raise FetchError(f"surah {sura}: got an aya of surah {item.sura}")
        if not item.arabic_text.strip():
            raise FetchError(f"surah {sura}: aya {item.aya} has no Arabic")
        ayas[int(item.aya)] = item.arabic_text
    if list(ayas) != list(range(1, len(ayas) + 1)):
        raise FetchError(f"surah {sura}: ayas are not 1 to {len(ayas)} in order")
    return ayas


def referenced_surahs(root: Path) -> list[int]:
    """Every surah the lesson files cite, in a quran block or in the text (Quran 2:30–31, 2:37, ...)."""
    surahs: set[int] = set()
    for path in (root / "content" / "lessons").glob("*.md"):
        surahs.update(ref.surah for ref in refs_in_text(path.read_text(encoding="utf-8")))
    return sorted(surahs)


def build_snapshot(surahs: list[int], fetch: Fetch) -> QuranSnapshot:
    return QuranSnapshot(
        source=SOURCE,
        translation_key=TRANSLATION_KEY,
        surahs={str(n): {str(a): text for a, text in fetch_surah(n, fetch).items()} for n in sorted(surahs)},
    )


def snapshot_bytes(snapshot: QuranSnapshot) -> bytes:
    data = json.dumps(snapshot.model_dump(), ensure_ascii=False, indent=1, sort_keys=False)
    return (data + "\n").encode("utf-8")


def _section(digest: str, surahs: list[int]) -> str:
    return "\n".join(
        [
            SECTION_START,
            "## Quran Arabic (Uthmani)",
            "",
            f"- file: {SNAPSHOT_FILE.as_posix()}",
            f"- sha256: {digest}",
            f"- source: {SOURCE}",
            f"- surahs: {', '.join(str(n) for n in surahs)}",
            "- pinned by: tools/build_content/fetch_quran.py after Josh approved the download (H-16)",
            "- checked on every build (CT-4); a changed file fails until this record is updated and re-approved",
            SECTION_END,
        ]
    )


def write_snapshot(root: Path, snapshot: QuranSnapshot) -> str:
    """Write the snapshot and record its SHA-256 in SOURCES.md. Returns the hash."""
    data = snapshot_bytes(snapshot)
    digest = sha256_of(data)
    path = root / SNAPSHOT_FILE
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    sources = root / SOURCES_FILE
    section = _section(digest, snapshot.surah_numbers())
    text = sources.read_text(encoding="utf-8") if sources.exists() else "# Sources\n"
    start, end = text.find(SECTION_START), text.find(SECTION_END)
    if start >= 0 and end > start:
        text = text[:start] + section + text[end + len(SECTION_END) :]
    else:
        text = text.rstrip("\n") + "\n\n" + section + "\n"
    sources.write_text(text, encoding="utf-8")
    return digest


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="fetch_quran", description=__doc__)
    parser.add_argument("--approved-h16", action="store_true", help="Josh approved the quranenc.com download (H-16)")
    parser.add_argument("--root", type=Path, default=REPO)
    args = parser.parse_args(argv)
    if os.environ.get("CI"):
        print("refusing to run in CI: the content build is offline", file=sys.stderr)
        return 2
    if not args.approved_h16:
        print("refusing to download without --approved-h16 (Josh approves the download, H-16)", file=sys.stderr)
        return 2
    surahs = referenced_surahs(args.root)
    print(f"downloading {len(surahs)} surahs: {', '.join(str(n) for n in surahs)}")
    snapshot = build_snapshot(surahs, http_fetch)
    digest = write_snapshot(args.root, snapshot)
    print(f"wrote {SNAPSHOT_FILE} (sha256 {digest}); recorded in {SOURCES_FILE}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
