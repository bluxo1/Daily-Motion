from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "active_workout_editing_connected_http_test.dart"
CASES = {
    "v5 active workout feed and snapshot agree and older clients refuse safely",
    "offline active workout commands converge on a second Flutter client",
}


def verify(result: CompletedProcess[str]) -> None:
    assert result.returncode == 0, "Connected workout editing test failed"
    assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases=CASES)


def test_active_workout_editing_connected(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=verify,
        case_count=len(CASES),
    )
