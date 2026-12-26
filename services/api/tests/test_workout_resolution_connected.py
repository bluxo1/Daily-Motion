"""Workout resolution acceptance using real SQLite, FastAPI and restricted PostgreSQL."""

import subprocess
from pathlib import Path
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "workout_resolution_connected_http_test.dart"
CASES = {
    "Keep local resumes an offline queue and converges through contract 1",
    "Keep local retries exact bytes after losing a committed HTTP acknowledgement",
    "Keep local retains the local branch after a stale server revision",
    "Keep local retains the local branch after a server generation change",
    "Keep remote confirms in the app, resumes offline work and converges through contract 1",
    "Keep remote retries lost acknowledgement and rolls back an interrupted local installation",
    "Keep remote retains the local branch after a stale server revision",
    "Keep remote retains the local branch after a server generation change",
    "Save both confirms in the app, resumes offline work and converges through contract 1",
    "Save both retries lost acknowledgement and rolls back an interrupted local installation",
    "Save both retains the local branch after a stale server revision",
    "Save both retains the local branch after a server generation change",
}


def validate_result(result: subprocess.CompletedProcess[str]) -> None:
    assert result.returncode == 0, "Connected workout resolution process failed"
    assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases=CASES), (
        "Connected workout resolution cases were skipped, failed or incomplete"
    )


def test_workout_resolution_with_real_postgres(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=validate_result,
        case_count=len(CASES),
        with_generation_control=True,
    )
