from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "workout_set_insertion_connected_http_test.dart"
CASES = {"offline set insertion uses a compatible snapshot and preserves both changed workouts"}


def verify(result: CompletedProcess[str]) -> None:
    assert result.returncode == 0, "Connected workout set insertion test failed"
    assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases=CASES)


def test_workout_set_insertion_connected(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    run_flutter_http(
        owner, monkeypatch, tmp_path, test_file=TEST_FILE, validate_result=verify, case_count=1
    )
