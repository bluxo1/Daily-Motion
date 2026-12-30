from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "supersets_connected_http_test.dart"
CASES = {
    "grouped routines and offline workout rounds converge across devices",
    "offline undo survives restart and reviewed conflicts converge without replaying stale sets",
}


def verify(result: CompletedProcess[str]) -> None:
    assert result.returncode == 0, "Connected superset test failed"
    assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases=CASES)


def test_supersets_connected(owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=verify,
        case_count=len(CASES),
    )
