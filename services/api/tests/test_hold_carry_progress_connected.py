from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID

import pytest

from tests.test_flutter_connected import connected_passed, run_flutter_http
from tests.test_privacy import POSIX_LEDGER

TEST_FILE = "hold_carry_progress_connected_http_test.dart"
CASE = "two devices recompute hold and carry progress after correction, undo and erasure"


@POSIX_LEDGER
def test_hold_carry_progress_connected(
    owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    def verify(result: CompletedProcess[str]) -> None:
        assert result.returncode == 0, "Connected hold/carry progress failed"
        assert connected_passed(result.stdout, test_file=TEST_FILE, expected_cases={CASE})

    run_flutter_http(
        owner,
        monkeypatch,
        tmp_path,
        test_file=TEST_FILE,
        validate_result=verify,
        case_count=1,
        showcase=True,
    )
