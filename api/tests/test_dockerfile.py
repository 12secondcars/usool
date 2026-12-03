"""Static checks on the image definition (a real `docker build` and smoke run belong in CI, G1-27)."""

import re
from pathlib import Path

API = Path(__file__).resolve().parent.parent
DOCKERFILE = (API / "Dockerfile").read_text()
INSTRUCTIONS = [line for line in DOCKERFILE.splitlines() if line.strip() and not line.lstrip().startswith("#")]


def test_the_image_runs_as_a_non_root_user() -> None:
    users = [line for line in INSTRUCTIONS if line.startswith("USER ")]
    assert users, "no USER instruction"
    assert users[-1].split()[1] not in {"root", "0"}


def test_the_image_is_slim_and_pins_uv() -> None:
    bases = [line for line in INSTRUCTIONS if line.startswith("FROM ")]
    assert all("slim" in line for line in bases)
    assert re.search(r"astral-sh/uv:\d+\.\d+\.\d+", DOCKERFILE)


def test_no_secret_is_baked_into_the_image() -> None:
    declared = [line for line in INSTRUCTIONS if line.startswith(("ENV ", "ARG "))]
    text = "\n".join(declared)
    for name in ("ISLAMICAPI_KEY", "DATABASE_URL", "SENTRY_DSN", "API_KEY", "PASSWORD", "TOKEN", "SECRET"):
        assert name not in text, name


def test_only_the_app_is_copied_in() -> None:
    copies = [line.split() for line in INSTRUCTIONS if line.startswith("COPY ") and "--from" not in line]
    copied = {part for line in copies for part in line[1:-1]}
    assert copied <= {"pyproject.toml", "uv.lock", "app"}
    ignore = (API / ".dockerignore").read_text()
    for excluded in ("tests/", "mock_upstream/", ".env*", ".venv/"):
        assert excluded in ignore


def test_the_server_does_not_write_the_client_address_to_its_access_log() -> None:
    assert "--no-access-log" in DOCKERFILE
