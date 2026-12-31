from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http

TEST_FILE = "routine_measurements_connected_http_test.dart"
CASE = "contract 8 restores measured routine targets and the original workout plan"


@pytest.mark.parametrize("showcase", [False, True], ids=["test", "invited-showcase"])
def test_routine_measurements_connected(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path, showcase: bool
) -> None:
    def verify(result: CompletedProcess[str]) -> None:
        assert result.returncode == 0, "Connected measured routine failed"
        assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases={CASE})

    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=verify,
        case_count=1,
        showcase=showcase,
        dart_defines=("DM_MEASURED_ROUTINE_TARGETS=true",),
    )
