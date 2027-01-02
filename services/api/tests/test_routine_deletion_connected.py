from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "routine_deletion_connected_http_test.dart"
CASE = "offline routine deletion survives restart and retires stale peers"
RELEASE_CASE = "routine deletion is excluded from release builds"


def test_routine_deletion_connected(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    def verify(result: CompletedProcess[str]) -> None:
        assert result.returncode == 0, "Connected routine deletion failed"
        assert connected_passed(
            result.stdout, test_file=TEST_FILE, expected_cases={CASE, RELEASE_CASE}
        )

    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=verify,
        case_count=2,
        showcase=True,
        dart_defines=("DM_ROUTINE_DELETION=true",),
    )
