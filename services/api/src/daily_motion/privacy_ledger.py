"""Independent, payload-free checkpoints for the isolated showcase database.

The mount is provisioned out of band and excluded from database backup/restore.
A committed checkpoint ahead of the database blocks access until reconciliation.
"""

import hashlib
import json
import os
from contextlib import suppress
from pathlib import Path
from tempfile import NamedTemporaryFile
from uuid import UUID

from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from daily_motion.config import settings
from daily_motion.models import RetiredId


def _unverified() -> HTTPException:
    return HTTPException(503, detail={"code": "privacy_checkpoint_unverified"})


def directory() -> Path:
    config = settings()
    if config.showcase_erasure_ledger_dir is None or config.showcase_erasure_ledger_id is None:
        raise _unverified()
    path = config.showcase_erasure_ledger_dir
    try:
        if not path.is_absolute() or (path / "ledger-id").read_bytes().strip() != str(
            config.showcase_erasure_ledger_id
        ).encode("ascii"):
            raise _unverified()
    except OSError:
        raise _unverified() from None
    return path


def check_readiness() -> None:
    path = directory()
    if not os.access(path, os.W_OK | os.X_OK):
        raise _unverified()


def _checkpoint(path: Path, owner: UUID) -> tuple[int, bool, str]:
    try:
        raw = json.loads((path / f"{owner}.json").read_bytes())
    except FileNotFoundError:
        # Distinguish an absent owner file from a disappearing mount.
        directory()
        return 0, False, ""
    except (OSError, ValueError):
        raise _unverified() from None
    if (
        not isinstance(raw, dict)
        or type(raw.get("epoch")) is not int
        or raw["epoch"] < 1
        or type(raw.get("retired")) is not bool
        or not isinstance(raw.get("retired_ids_digest"), str)
    ):
        raise _unverified()
    return raw["epoch"], raw["retired"], raw["retired_ids_digest"]


def _digest(db: Session, owner: UUID, epoch: int, retired: bool) -> str:
    if epoch == 0 or retired:
        return ""
    digest = hashlib.sha256()
    ids = db.scalars(select(RetiredId.id).where(RetiredId.owner_id == owner).order_by(RetiredId.id))
    for identifier in ids:
        digest.update(identifier.bytes)
    return digest.hexdigest()


def verify(db: Session, owner: UUID, epoch: int, *, retired: bool = False) -> None:
    if settings().environment == "showcase" and _checkpoint(directory(), owner) != (
        epoch,
        retired,
        _digest(db, owner, epoch, retired),
    ):
        raise _unverified()


def advance(db: Session, owner: UUID, epoch: int, *, retired: bool = False) -> None:
    if settings().environment != "showcase":
        return
    if os.name != "posix":
        raise _unverified()
    path = directory()
    # The caller already verified the preceding checkpoint under the owner lock.
    previous_epoch, previous_retired, _ = _checkpoint(path, owner)
    if (previous_epoch, previous_retired) != (epoch - 1, False):
        raise _unverified()
    checkpoint = {
        "epoch": epoch,
        "retired": retired,
        "retired_ids_digest": _digest(db, owner, epoch, retired),
    }
    pending: Path | None = None
    try:
        with NamedTemporaryFile(dir=path, delete=False) as output:
            pending = Path(output.name)
            output.write(json.dumps(checkpoint).encode("ascii"))
            output.flush()
            os.fsync(output.fileno())
        os.replace(pending, path / f"{owner}.json")
        pending = None
        fd = os.open(path, os.O_RDONLY)
        try:
            os.fsync(fd)
        finally:
            os.close(fd)
    except OSError:
        raise _unverified() from None
    finally:
        if pending is not None:
            with suppress(OSError):
                pending.unlink(missing_ok=True)
