from pathlib import Path
from subprocess import CompletedProcess
from uuid import UUID, uuid4

import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from pydantic import ValidationError

from daily_motion import main, privacy_ledger
from daily_motion.config import Settings
from tests.test_flutter_connected import connected_passed, run_flutter_http
from tests.test_staging import hosted

TEST_FILE = "showcase_connected_http_test.dart"
CASE = "showcase owner finishes offline and restores history, progress and private data"


def test_showcase_readiness_requires_writable_ledger(
    monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    ledger_id = uuid4()
    (tmp_path / "ledger-id").write_text(str(ledger_id), encoding="ascii")
    config = Settings(
        **(
            hosted()
            | {
                "environment": "showcase",
                "showcase_owner_ids": [uuid4()],
                "showcase_erasure_ledger_dir": tmp_path,
                "showcase_erasure_ledger_id": ledger_id,
            }
        )
    )
    monkeypatch.setattr(main, "settings", lambda: config)
    monkeypatch.setattr(privacy_ledger, "settings", lambda: config)
    monkeypatch.setattr(main, "database_readiness", lambda: None)
    with TestClient(main.app) as client:
        assert client.get("/healthz").json()["status"] == "ok"
        assert client.get("/readyz").json() == {"status": "ready"}
        monkeypatch.setattr(privacy_ledger.os, "access", lambda path, mode: False)
        response = client.get("/readyz")
        assert response.status_code == 503
        assert response.json() == {"detail": {"code": "privacy_checkpoint_unverified"}}


@pytest.mark.parametrize("environment", ["staging", "production"])
def test_showcase_allowlist_cannot_enable_other_environments(environment: str) -> None:
    with pytest.raises(ValidationError, match="Showcase requires a dedicated owner allowlist"):
        Settings(**{"environment": environment, "showcase_owner_ids": [uuid4()]})
    assert not Settings(**{"environment": environment}).allows_v7_internal_writes(uuid4())


def test_showcase_requires_allowlist_and_hosted_configuration() -> None:
    owner = uuid4()
    with pytest.raises(ValidationError, match="Showcase requires a dedicated owner allowlist"):
        Settings(environment="showcase")
    with pytest.raises(ValidationError, match="Synthetic verification keys"):
        Settings(
            environment="showcase",
            showcase_owner_ids=frozenset({owner}),
            jwt_public_key_file="test.pem",
        )

    config = Settings(**(hosted() | {"environment": "showcase", "showcase_owner_ids": [owner]}))
    config.validate_hosted()
    assert config.allows_v7_internal_writes(owner)
    assert not config.allows_v7_internal_writes(uuid4())
    invalid = config.model_copy(update={"database_url": "postgresql+psycopg://user:pass@host/db"})
    with pytest.raises(HTTPException) as error:
        invalid.validate_hosted()
    assert error.value.detail == {"code": "service_not_configured"}


def test_showcase_connected(owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    def verify(result: CompletedProcess[str]) -> None:
        assert result.returncode == 0, "Connected showcase journey failed"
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
