import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from subprocess import CompletedProcess
from typing import Any
from uuid import UUID, uuid4

import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import Engine, text
from sqlalchemy.orm import Session

from daily_motion import privacy_ledger
from daily_motion.auth import verified_owner
from daily_motion.config import settings
from daily_motion.contracts import Operation
from daily_motion.main import app
from daily_motion.privacy import WorkoutErasureRequest, erase_account, erase_workout, export_account
from daily_motion.sync import accept, bootstrap, me, snapshot_page
from tests.test_flutter_connected import connected_passed, run_flutter_http
from tests.test_sync import record

POSIX_LEDGER = pytest.mark.skipif(os.name != "posix", reason="durable showcase directory fsync")
CASE = "privacy export and erasure preserve isolation and reject stale devices"
TEST_FILE = "privacy_connected_http_test.dart"


@pytest.fixture
def ledger(owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> Path:
    identifier = str(uuid4())
    (tmp_path / "ledger-id").write_text(identifier, encoding="ascii")
    monkeypatch.setenv("DM_ENVIRONMENT", "showcase")
    monkeypatch.setenv("DM_SHOWCASE_OWNER_IDS", f'["{owner}"]')
    monkeypatch.setenv("DM_SHOWCASE_ERASURE_LEDGER_DIR", str(tmp_path))
    monkeypatch.setenv("DM_SHOWCASE_ERASURE_LEDGER_ID", identifier)
    settings.cache_clear()
    return tmp_path


def reviewed(create: Operation, context: dict[str, Any]) -> WorkoutErasureRequest:
    return WorkoutErasureRequest(
        mutation_id=uuid4(),
        installation_id=create.installation_id,
        aggregate_type="workout_session",
        aggregate_id=create.aggregate_id,
        expected_revision=1,
        expected_generation=context["generation"],
        occurred_at=create.occurred_at,
        confirmation="delete_workout",
    )


def test_privacy_routes_preserve_production_admission(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("DM_ENVIRONMENT", "production")
    settings.cache_clear()
    monkeypatch.setitem(app.dependency_overrides, verified_owner, lambda: uuid4())
    try:
        with TestClient(app) as client:
            assert client.get("/v7/privacy/export").status_code == 404
            bad = client.post(
                "/v7/privacy/workout-deletion", json={"confirmation": "private input"}
            )
            assert bad.status_code == 422
            assert "private input" not in bad.text
    finally:
        settings.cache_clear()


def test_invalid_mount_fails_closed(owner: UUID, ledger: Path) -> None:
    (ledger / "ledger-id").unlink()
    with pytest.raises(HTTPException) as denied:
        me(owner, 7)
    assert denied.value.detail == {"code": "privacy_checkpoint_unverified"}


@POSIX_LEDGER
def test_erasure_serializes_with_edits_and_denies_stale_restore(
    owner: UUID, ledger: Path, create_body: dict[str, Any], admin_engine: Engine
) -> None:
    create = Operation.model_validate(create_body)
    assert accept(owner, create, 7)["status"] == "accepted"
    old = bootstrap(owner, create.installation_id, 7)
    context = me(owner, 7)
    request = reviewed(create, context)
    stale_edit = record(create_body)

    def delete_session() -> int:
        try:
            erase_workout(owner, request)
        except HTTPException as error:
            return error.status_code
        return 200

    with ThreadPoolExecutor(2) as workers:
        removal = workers.submit(delete_session)
        edit = workers.submit(accept, owner, stale_edit, 7)
        outcome = edit.result(timeout=15)
        status = removal.result(timeout=15)
    if outcome["status"] == "accepted":
        assert status == 409
        altered = request.model_copy(update={"expected_revision": 2, "mutation_id": uuid4()})
        erase_workout(owner, altered)
    else:
        assert status == 200
        assert outcome["error"]["code"] == "retired_id"
        # Response loss can be retried without a second erasure or epoch advance.
        erase_workout(owner, request)

    assert me(owner, 7)["erasure_epoch"] == context["erasure_epoch"] + 1
    with pytest.raises(HTTPException) as snapshot:
        snapshot_page(owner, old["token"], 0, 7)
    assert snapshot.value.status_code == 409
    assert create_body["payload"]["name"].encode() not in export_account(owner)

    # A backup predating this delete has a lower epoch. A diverged image with
    # the same epoch but the wrong retired-ID set is also denied.
    with admin_engine.begin() as db:
        db.execute(
            text("UPDATE training.owner_state SET erasure_epoch=0 WHERE owner_id=:owner"),
            {"owner": owner},
        )
    with pytest.raises(HTTPException, match="privacy_checkpoint_unverified"):
        export_account(owner)
    with admin_engine.begin() as db:
        db.execute(
            text("UPDATE training.owner_state SET erasure_epoch=1 WHERE owner_id=:owner"),
            {"owner": owner},
        )
        db.execute(text("DELETE FROM training.retired_ids WHERE owner_id=:owner"), {"owner": owner})
    with pytest.raises(HTTPException, match="privacy_checkpoint_unverified"):
        me(owner, 7)


@POSIX_LEDGER
def test_failed_external_checkpoint_rolls_back_erasure(
    owner: UUID, ledger: Path, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    create = Operation.model_validate(create_body)
    assert accept(owner, create, 7)["status"] == "accepted"
    request = reviewed(create, me(owner, 7))

    def fail(*args: Any, **kwargs: Any) -> None:
        raise OSError("synthetic write error")

    monkeypatch.setattr(privacy_ledger.os, "replace", fail)
    with pytest.raises(HTTPException, match="privacy_checkpoint_unverified"):
        erase_workout(owner, request)
    assert str(create.aggregate_id).encode() in export_account(owner)
    assert me(owner, 7)["erasure_epoch"] == 0


@POSIX_LEDGER
def test_uncertain_commit_leaves_owner_fenced(
    owner: UUID, ledger: Path, create_body: dict[str, Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    create = Operation.model_validate(create_body)
    accept(owner, create, 7)
    request = reviewed(create, me(owner, 7))
    advance = privacy_ledger.advance

    def fail_after_publish(db: Session, account: UUID, epoch: int) -> None:
        advance(db, account, epoch)
        raise RuntimeError("synthetic crash after checkpoint")

    monkeypatch.setattr(privacy_ledger, "advance", fail_after_publish)
    with pytest.raises(RuntimeError, match="synthetic crash"):
        erase_workout(owner, request)
    with pytest.raises(HTTPException, match="privacy_checkpoint_unverified"):
        export_account(owner)


@POSIX_LEDGER
def test_account_retirement_replays_without_epoch_change(
    owner: UUID, ledger: Path, admin_engine: Engine, create_body: dict[str, Any]
) -> None:
    create = Operation.model_validate(create_body)
    accept(owner, create, 7)
    assert erase_account(owner) == erase_account(owner)
    with admin_engine.connect() as db:
        for table in ("workouts", "changes", "receipts", "profiles", "snapshots"):
            assert not db.scalar(
                text(f"SELECT count(*) FROM training.{table} WHERE owner_id=:owner"),
                {"owner": owner},
            )
        assert (
            db.scalar(
                text("SELECT erasure_epoch FROM training.owner_state WHERE owner_id=:owner"),
                {"owner": owner},
            )
            == 1
        )
    with pytest.raises(HTTPException, match="account_inactive"):
        accept(owner, create, 7)
    with admin_engine.begin() as db:
        db.execute(
            text(
                "UPDATE training.owner_state SET status='active', erasure_epoch=0 "
                "WHERE owner_id=:owner"
            ),
            {"owner": owner},
        )
    with pytest.raises(HTTPException, match="privacy_checkpoint_unverified"):
        export_account(owner)


@POSIX_LEDGER
def test_privacy_connected(owner: UUID, monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    def verify(result: CompletedProcess[str]) -> None:
        assert result.returncode == 0, "Connected privacy journey failed"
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
