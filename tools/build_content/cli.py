"""Command line for the content tools."""

from __future__ import annotations

import argparse
from pathlib import Path

from .schema import json_schema_text

REPO = Path(__file__).resolve().parents[2]


def write_schema(root: Path) -> Path:
    path = root / "content" / "content-schema.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json_schema_text(), encoding="utf-8")
    return path


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="build_content")
    parser.add_argument(
        "command",
        choices=[
            "schema",
            "check",
            "build",
            "reviews",
            "refresh-reviews",
            "import-spec",
            "quran-snapshot",
            "link-check-ins",
            "quran-packet",
        ],
    )
    parser.add_argument(
        "--from-ref", default=None, help="with quran-packet: the commit whose lessons still carry typed Arabic"
    )
    parser.add_argument("--root", type=Path, default=REPO, help="repository root (default: this checkout)")
    parser.add_argument("--review-packet", metavar="LESSON_ID", help="with build: also print a review packet")
    parser.add_argument("--launch", action="store_true", help="CT-9 at the launch gate: pending records fail")
    args = parser.parse_args(argv)
    root: Path = args.root
    if args.command == "schema":
        print(f"wrote {write_schema(root).relative_to(root)}")
        return 0
    if args.command == "import-spec":
        from .spec_import import write_files

        written = write_files(root)
        print(f"wrote {len(written)} files from docs/09-content-spec.md: {', '.join(p.as_posix() for p in written)}")
        return 0
    if args.command in ("quran-snapshot", "link-check-ins"):
        from . import quran_migration

        try:
            done = (
                quran_migration.run(root) if args.command == "quran-snapshot" else quran_migration.link_check_ins(root)
            )
        except quran_migration.MigrationError as error:
            print(f"stopped, nothing written: {error}")
            return 1
        print(f"{args.command}: changed lessons {', '.join(done) or 'none'}; records re-stamped (still pending)")
        return 0
    if args.command == "quran-packet":
        from . import quran_migration

        try:
            path = quran_migration.regenerate_packet(root, args.from_ref or quran_migration.TYPED_REF)
        except quran_migration.MigrationError as error:
            print(f"stopped, nothing written: {error}")
            return 1
        print(f"wrote {path.relative_to(root)}")
        return 0
    if args.command == "refresh-reviews":
        from .reviews import refresh_pending

        done = refresh_pending(root)
        print(f"refreshed {len(done)} pending ReviewRecord(s) (still pending): {', '.join(done) or 'none'}")
        return 0
    if args.command == "reviews":
        from .reviews import create_missing

        created = create_missing(root)
        print(f"created {len(created)} pending ReviewRecord(s): {', '.join(created) or 'none'}")
        return 0
    from .checks import run_checks
    from .pack import build, review_packet

    ok = run_checks(root, launch=args.launch)
    if args.command == "check":
        return 0 if ok else 1
    if not ok:
        print("build stopped: content checks failed")
        return 1
    print(build(root))
    if args.review_packet:
        print(review_packet(root, args.review_packet))
    return 0
