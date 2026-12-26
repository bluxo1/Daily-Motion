from collections.abc import Iterator
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import Engine, text

from daily_motion.accounts import initialize_account, mark_account_retired
from daily_motion.auth import verified_owner
from daily_motion.main import app
from daily_motion.models import Profile, TrainingPreferences
from daily_motion.sync import next_transaction, owner_guard

PATH = "/v4/account/training-preferences"


@pytest.fixture
def client(owner: UUID) -> Iterator[TestClient]:
    app.dependency_overrides[verified_owner] = lambda: owner
    try:
        with TestClient(app) as client:
            yield client
    finally:
        app.dependency_overrides.pop(verified_owner, None)


def edit(state: dict[str, Any], **fields: Any) -> dict[str, Any]:
    return {
        "mutation_id": str(uuid4()),
        "expected_revision": state["revision"],
        "expected_generation": state["generation"],
        **fields,
    }


def test_new_owner_requires_setup_while_legacy_contract_stays_unchanged(
    owner: UUID, client: TestClient
) -> None:
    new_owner = uuid4()
    original = initialize_account(new_owner)
    assert original["profile"] == {"unit": "kg"}
    app.dependency_overrides[verified_owner] = lambda: new_owner
    first = client.get(PATH).json()
    assert first == {
        "owner_id": str(new_owner),
        "generation": original["generation"],
        "revision": 0,
        "setup": "required",
        "unit": None,
        "focus": None,
        "effort_scale": None,
    }
    assert client.put(PATH, json=edit(first, action="skip")).status_code == 409
    assert initialize_account(new_owner)["profile"] == {"unit": "kg"}
    assert client.get(PATH).json() == first
    accepted = client.put(
        PATH, json=edit(first, action="save", unit="lb", focus="strength", effort_scale="rpe")
    ).json()
    assert accepted["preferences"]["setup"] == "complete"
    assert accepted["preferences"]["unit"] == "lb"
    assert initialize_account(new_owner)["profile"] == {"unit": "kg"}


def test_existing_owner_can_skip_and_confirm_choices_later(owner: UUID, client: TestClient) -> None:
    with next_transaction(owner) as db:
        db.add(Profile(owner_id=owner, unit="lb"))
    initial = client.get(PATH).json()
    assert initial["setup"] == "optional"
    assert initial["unit"] is None
    skip = edit(initial, action="skip")
    saved = client.put(PATH, json=skip).json()
    assert saved["preferences"]["setup"] == "skipped"
    assert client.put(PATH, json=skip).json() == {**saved, "status": "duplicate"}
    after = client.put(
        PATH,
        json=edit(
            saved["preferences"], action="save", unit="kg", focus="hypertrophy", effort_scale=None
        ),
    ).json()
    assert after["preferences"]["revision"] == 2
    assert after["preferences"]["setup"] == "complete"
    assert client.get(PATH).json() == after["preferences"]


def test_stale_revision_and_generation_preserve_confirmed_preferences(
    owner: UUID, client: TestClient
) -> None:
    initialize_account(owner)
    initial = client.get(PATH).json()
    first = edit(initial, action="save", unit="lb", focus="strength", effort_scale="rpe")
    second = edit(initial, action="save", unit="kg", focus="hypertrophy", effort_scale="rir")
    accepted = client.put(PATH, json=first).json()
    assert client.put(PATH, json=first).json() == {**accepted, "status": "duplicate"}
    assert client.put(PATH, json={**first, "unit": "kg"}).status_code == 409
    assert client.put(PATH, json=second).json() == {**accepted, "status": "conflict"}

    with next_transaction(owner) as db:
        state = owner_guard(db, owner)
        state.generation = uuid4()
    current = client.get(PATH).json()
    assert current["generation"] != accepted["preferences"]["generation"]
    assert client.put(PATH, json={**second, "expected_revision": current["revision"]}).json() == {
        "status": "conflict",
        "preferences": current,
    }
    assert current["unit"] == "lb"


def test_profile_rls_and_retirement_preserve_owner_isolation(
    owner: UUID, client: TestClient, database: Engine
) -> None:
    initialize_account(owner)
    peer = uuid4()
    initialize_account(peer)
    initial = client.get(PATH).json()
    saved = client.put(
        PATH, json=edit(initial, action="save", unit="lb", focus="strength", effort_scale="rir")
    )
    assert saved.status_code == 200
    with next_transaction(peer) as db:
        assert db.get(TrainingPreferences, owner) is None
        assert (
            db.execute(
                text("UPDATE training.training_preferences SET unit='kg' WHERE owner_id=:owner"),
                {"owner": owner},
            ).rowcount
            == 0
        )
    with database.connect() as connection:
        assert connection.scalar(text("SELECT count(*) FROM training.training_preferences")) == 0
    app.dependency_overrides[verified_owner] = lambda: peer
    assert client.get(PATH).json()["unit"] is None
    assert client.put(PATH, json={"owner_id": str(owner)}).status_code == 422
    mark_account_retired(owner)
    with next_transaction(owner) as db:
        assert db.get(TrainingPreferences, owner) is None
    app.dependency_overrides[verified_owner] = lambda: owner
    assert client.get(PATH).status_code == 403


def test_migration_preserves_legacy_profile_without_inferring_choice(
    owner: UUID, admin_engine: Engine
) -> None:
    config = Config(str(Path(__file__).parents[1] / "alembic.ini"))
    config.set_main_option("script_location", str(Path(__file__).parents[1] / "migrations"))
    with admin_engine.connect() as db:
        transaction = db.begin()
        try:
            db.execute(text("DROP TABLE training.training_preferences"))
            db.execute(text("UPDATE public.alembic_version SET version_num='0005'"))
            db.execute(
                text("INSERT INTO training.profiles(owner_id,unit) VALUES(:id,'lb')"), {"id": owner}
            )
            config.attributes["connection"] = db
            with db.begin_nested():
                command.upgrade(config, "head")
            assert db.scalar(text("SELECT version_num FROM public.alembic_version")) == "0006"
            assert (
                db.scalar(
                    text("SELECT unit FROM training.profiles WHERE owner_id=:id"), {"id": owner}
                )
                == "lb"
            )
            assert db.scalar(text("SELECT count(*) FROM training.training_preferences")) == 0
            with pytest.raises(RuntimeError, match="Preference history must be retained"):
                with db.begin_nested():
                    command.downgrade(config, "0005")
            assert db.scalar(text("SELECT version_num FROM public.alembic_version")) == "0006"
        finally:
            transaction.rollback()
