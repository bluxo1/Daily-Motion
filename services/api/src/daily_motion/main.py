from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, FastAPI, HTTPException, Path, Query, Request, Response
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.openapi.utils import get_openapi
from fastapi.responses import JSONResponse
from fastapi.security import HTTPAuthorizationCredentials
from pydantic import BaseModel
from sqlalchemy.exc import SQLAlchemyError
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from daily_motion import privacy_ledger
from daily_motion.accounts import current_provider_identity, initialize_account
from daily_motion.auth import bearer, recently_verified_owner, verified_owner
from daily_motion.config import settings
from daily_motion.contracts import (
    BATCH_LIMIT,
    AccountInitializeRequest,
    AccountResponse,
    BootstrapManifest,
    BootstrapRequest,
    CreateSession,
    EmptyPayload,
    MeResponse,
    OperationV2,
    PullResponse,
    PushRequest,
    PushRequestV2,
    PushResponse,
    RecordSet,
    SnapshotPage,
    TrainingPreferencesCommand,
    TrainingPreferencesResult,
    TrainingPreferencesState,
    WorkoutResolution,
    WorkoutResolutionResult,
)
from daily_motion.db import database_readiness
from daily_motion.measurement_contracts import (
    MEASURED_PAYLOADS,
    BootstrapManifest6,
    MeasuredWorkoutOperation,
    MeResponse6,
    PullResponse6,
    PushRequest6,
    PushResponse6,
    SnapshotPage6,
    WorkoutResolution6,
)
from daily_motion.privacy import (
    AccountErasureRequest,
    AccountErasureResult,
    AccountExport,
    WorkoutErasureRequest,
    WorkoutErasureResult,
    erase_account,
    erase_workout,
    export_account,
    require_showcase,
)
from daily_motion.routine_contracts import (
    BootstrapManifest3,
    MeResponse3,
    PublishRoutineTemplate,
    PullResponse3,
    PushRequest3,
    PushResponse3,
    SnapshotPage3,
)
from daily_motion.routine_deletion_contracts import (
    BootstrapManifest9,
    MeResponse9,
    PullResponse9,
    PushRequest9,
    PushResponse9,
    SnapshotPage9,
)
from daily_motion.routine_measurement_contracts import (
    BootstrapManifest8,
    CreateRoutineSession8,
    MeResponse8,
    PublishRoutineTemplate8,
    PullResponse8,
    PushRequest8,
    PushResponse8,
    SnapshotPage8,
    WorkoutResolution8,
)
from daily_motion.superset_contracts import (
    V7_WORKOUT_PAYLOADS,
    BootstrapManifest7,
    MeResponse7,
    PublishRoutineTemplate7,
    PullResponse7,
    PushRequest7,
    PushResponse7,
    RoutineOperation7,
    SnapshotPage7,
    SupersetWorkoutOperation,
    WorkoutResolution7,
)
from daily_motion.sync import accept, bootstrap, me, pull, snapshot_page, validate_snapshot
from daily_motion.training_preferences import read_preferences, write_preferences
from daily_motion.workout_editing_contracts import (
    EDIT_PAYLOADS,
    BootstrapManifest5,
    EditWorkoutOperation,
    MeResponse5,
    PullResponse5,
    PushRequest5,
    PushResponse5,
    ReplaceWorkoutStructure,
    SnapshotPage5,
    WorkoutResolution5,
)
from daily_motion.workout_notes import (
    PrivateNoteCommand,
    PrivateNoteResult,
    PrivateNoteState,
    read_note,
    write_note,
)
from daily_motion.workout_resolution import resolve


class BodyLimit:
    def __init__(self, app: ASGIApp) -> None:
        self.app = app

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return
        # Bound the raw body before JSON parsing, including chunked requests.
        parts: list[bytes] = []
        size = 0
        while True:
            message = await receive()
            if message["type"] == "http.disconnect":
                return
            part = message.get("body", b"")
            size += len(part)
            if size > BATCH_LIMIT:
                await Response(
                    '{"detail":{"code":"body_too_large"}}',
                    status_code=413,
                    media_type="application/json",
                )(scope, receive, send)
                return
            parts.append(part)
            if not message.get("more_body", False):
                break
        consumed = False

        async def bounded_receive() -> Message:
            nonlocal consumed
            if not consumed:
                consumed = True
                return {"type": "http.request", "body": b"".join(parts), "more_body": False}
            return await receive()

        await self.app(scope, bounded_receive, send)


app = FastAPI(title="Daily Motion foundation API", version="0.1.0")
app.add_middleware(BodyLimit)
Owner = Annotated[UUID, Depends(verified_owner)]


@app.exception_handler(SQLAlchemyError)
def database_unavailable(request: Request, error: SQLAlchemyError) -> JSONResponse:
    # SQLAlchemy exception strings can contain credentials, SQL parameters and
    # private workout payloads. Do not stringify/log or return the exception.
    return JSONResponse(
        status_code=503,
        content={"detail": {"code": "database_unavailable"}},
        headers={"Cache-Control": "private, no-store"},
    )


@app.exception_handler(RequestValidationError)
async def redact_note_error(request: Request, error: RequestValidationError) -> Response:
    if request.url.path.startswith(("/v4/workout-notes/", "/v7/privacy/")):
        message = (
            "Invalid note request"
            if request.url.path.startswith("/v4/workout-notes/")
            else "Invalid privacy request"
        )
        return JSONResponse(
            status_code=422,
            content={"detail": [{"loc": ["body"], "msg": message, "type": "value_error"}]},
        )
    return await request_validation_exception_handler(request, error)


@app.get("/v4/workout-notes/{workout}", response_model=PrivateNoteState)
def private_workout_note(workout: UUID, owner: Owner) -> dict[str, Any]:
    return read_note(owner, workout)


@app.put("/v4/workout-notes/{workout}", response_model=PrivateNoteResult)
def save_private_workout_note(
    workout: UUID,
    command: PrivateNoteCommand,
    owner: Owner,
) -> dict[str, Any]:
    return write_note(owner, workout, command)


def sync_openapi() -> dict[str, Any]:
    if app.openapi_schema is None:
        schema = get_openapi(title=app.title, version=app.version, routes=app.routes)
        components = schema["components"]["schemas"]
        # Describe command-specific payloads while keeping raw receipt/echo bytes.
        models: tuple[type[BaseModel], ...] = (
            CreateSession,
            RecordSet,
            EmptyPayload,
            OperationV2,
            PushRequestV2,
            PublishRoutineTemplate,
            PublishRoutineTemplate7,
            PublishRoutineTemplate8,
            CreateRoutineSession8,
            *EDIT_PAYLOADS.values(),
            *MEASURED_PAYLOADS.values(),
            *V7_WORKOUT_PAYLOADS.values(),
        )
        for model in models:
            definition = model.model_json_schema(ref_template="#/components/schemas/{model}")
            components.update(definition.pop("$defs", {}))
            components[model.__name__] = definition
        app.openapi_schema = schema
    return app.openapi_schema


app.openapi = sync_openapi  # type: ignore[method-assign]


@app.middleware("http")
async def private_responses(request: Request, call_next: Any) -> Response:
    expected = {"v3": "3", "v4": "4", "v5": "5", "v6": "6", "v7": "7", "v8": "8", "v9": "9"}.get(
        request.url.path.split("/")[1], "1"
    )
    if (
        request.url.path.startswith(
            ("/v1/", "/v3/", "/v4/", "/v5/", "/v6/", "/v7/", "/v8/", "/v9/")
        )
        and request.headers.get("X-DM-Contract", expected) != expected
    ):
        return Response(
            '{"detail":{"code":"upgrade_required"}}',
            status_code=426,
            media_type="application/json",
            headers={"Cache-Control": "private, no-store"},
        )
    response: Response = await call_next(request)
    response.headers["Cache-Control"] = "private, no-store"
    return response


@app.get("/healthz")
def health() -> dict[str, str]:
    return {"status": "ok", "milestone": "phase-0"}


@app.get("/readyz", include_in_schema=False)
def ready() -> dict[str, str]:
    config = settings()
    config.validate_hosted()
    if config.environment == "showcase":
        privacy_ledger.check_readiness()
    try:
        database_readiness()
    except SQLAlchemyError:
        raise HTTPException(503, detail={"code": "database_unavailable"}) from None
    return {"status": "ready"}


@app.get("/v1/me", response_model=MeResponse)
def get_me(owner: Owner) -> dict[str, Any]:
    return me(owner)


@app.post("/v1/account/initialize", response_model=AccountResponse)
def initialize(
    request: AccountInitializeRequest,
    owner: Owner,
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)],
) -> dict[str, Any]:
    current_provider_identity(owner, credentials.credentials)
    return initialize_account(owner)


@app.get("/v7/privacy/export", response_model=AccountExport)
def account_export(owner: Owner) -> Response:
    require_showcase()
    return Response(export_account(owner), media_type="application/json")


@app.post("/v7/privacy/workout-deletion", response_model=WorkoutErasureResult)
def workout_deletion(request: WorkoutErasureRequest, owner: Owner) -> WorkoutErasureResult:
    require_showcase()
    return erase_workout(owner, request)


@app.post("/v7/privacy/account-deletion", response_model=AccountErasureResult)
def account_deletion(
    request: AccountErasureRequest,
    owner: Annotated[UUID, Depends(recently_verified_owner)],
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)],
) -> AccountErasureResult:
    require_showcase()
    current_provider_identity(owner, credentials.credentials)
    return erase_account(owner)


@app.get("/v4/account/training-preferences", response_model=TrainingPreferencesState)
def training_preferences(owner: Owner) -> dict[str, Any]:
    return read_preferences(owner)


@app.put("/v4/account/training-preferences", response_model=TrainingPreferencesResult)
def edit_training_preferences(request: TrainingPreferencesCommand, owner: Owner) -> dict[str, Any]:
    return write_preferences(owner, request)


@app.post("/v4/sync/workout-resolution", response_model=WorkoutResolutionResult)
def resolve_workout(request: WorkoutResolution, owner: Owner) -> dict[str, Any]:
    return resolve(owner, request)


@app.post("/v1/sync/push", response_model=PushResponse)
def push(request: PushRequest, owner: Owner) -> dict[str, Any]:
    results = [accept(owner, op) for op in request.operations]
    context = me(owner)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v1/sync/pull", response_model=PullResponse)
def get_pull(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    return pull(owner, cursor, limit)


@app.post("/v1/sync/bootstrap", response_model=BootstrapManifest)
def post_bootstrap(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    return bootstrap(owner, request.installation_id)


@app.get(
    "/v1/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage,
    response_model_exclude_unset=True,
)
def get_page(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    return snapshot_page(owner, token, page)


@app.get("/v1/sync/bootstrap/validate", response_model=MeResponse)
def validate(owner: Owner, token: str) -> dict[str, Any]:
    return validate_snapshot(owner, token)


@app.get("/v3/me", response_model=MeResponse3)
def get_me3(owner: Owner) -> dict[str, Any]:
    return me(owner, 3)


@app.post("/v3/sync/push", response_model=PushResponse3)
def push3(request: PushRequest3, owner: Owner) -> dict[str, Any]:
    results = [accept(owner, op, 3) for op in request.operations]
    context = me(owner, 3)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v3/sync/pull", response_model=PullResponse3)
def get_pull3(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    return pull(owner, cursor, limit, 3)


@app.post("/v3/sync/bootstrap", response_model=BootstrapManifest3)
def post_bootstrap3(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    return bootstrap(owner, request.installation_id, 3)


@app.get(
    "/v3/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage3,
    response_model_exclude_unset=True,
)
def get_page3(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    return snapshot_page(owner, token, page, 3)


@app.get("/v3/sync/bootstrap/validate", response_model=MeResponse3)
def validate3(owner: Owner, token: str) -> dict[str, Any]:
    return validate_snapshot(owner, token, 3)


@app.get("/v5/me", response_model=MeResponse5)
def get_me5(owner: Owner) -> dict[str, Any]:
    return me(owner, 5)


@app.post("/v5/sync/push", response_model=PushResponse5)
def push5(request: PushRequest5, owner: Owner) -> dict[str, Any]:
    if settings().environment not in {"development", "test"} and any(
        isinstance(op, EditWorkoutOperation) for op in request.operations
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    results = [accept(owner, op, 5) for op in request.operations]
    context = me(owner, 5)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v5/sync/pull", response_model=PullResponse5)
def get_pull5(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    return pull(owner, cursor, limit, 5)


@app.post("/v5/sync/bootstrap", response_model=BootstrapManifest5)
def post_bootstrap5(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    return bootstrap(owner, request.installation_id, 5)


@app.get(
    "/v5/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage5,
    response_model_exclude_unset=True,
)
def get_page5(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    return snapshot_page(owner, token, page, 5)


@app.get("/v5/sync/bootstrap/validate", response_model=MeResponse5)
def validate5(owner: Owner, token: str) -> dict[str, Any]:
    return validate_snapshot(owner, token, 5)


@app.post("/v5/sync/workout-resolution", response_model=WorkoutResolutionResult)
def replace_workout_structure(request: WorkoutResolution5, owner: Owner) -> dict[str, Any]:
    if isinstance(request, ReplaceWorkoutStructure) and settings().environment not in {
        "development",
        "test",
    }:
        raise HTTPException(426, detail={"code": "upgrade_required"})
    return resolve(owner, request, contract=5)


@app.get("/v6/me", response_model=MeResponse6)
def get_me6(owner: Owner) -> dict[str, Any]:
    return me(owner, 6)


@app.post("/v6/sync/push", response_model=PushResponse6)
def push6(request: PushRequest6, owner: Owner) -> dict[str, Any]:
    if settings().environment not in {"development", "test"} and any(
        isinstance(op, (EditWorkoutOperation, MeasuredWorkoutOperation))
        for op in request.operations
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    results = [accept(owner, op, 6) for op in request.operations]
    context = me(owner, 6)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v6/sync/pull", response_model=PullResponse6)
def get_pull6(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    return pull(owner, cursor, limit, 6)


@app.post("/v6/sync/bootstrap", response_model=BootstrapManifest6)
def post_bootstrap6(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    return bootstrap(owner, request.installation_id, 6)


@app.get(
    "/v6/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage6,
    response_model_exclude_unset=True,
)
def get_page6(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    return snapshot_page(owner, token, page, 6)


@app.get("/v6/sync/bootstrap/validate", response_model=MeResponse6)
def validate6(owner: Owner, token: str) -> dict[str, Any]:
    return validate_snapshot(owner, token, 6)


@app.post("/v6/sync/workout-resolution", response_model=WorkoutResolutionResult)
def resolve_workout_measurements(request: WorkoutResolution6, owner: Owner) -> dict[str, Any]:
    if isinstance(request, ReplaceWorkoutStructure) and settings().environment not in {
        "development",
        "test",
    }:
        raise HTTPException(426, detail={"code": "upgrade_required"})
    return resolve(owner, request, contract=6)


@app.get("/v7/me", response_model=MeResponse7)
def get_me7(owner: Owner) -> dict[str, Any]:
    return me(owner, 7)


@app.post("/v7/sync/push", response_model=PushResponse7)
def push7(request: PushRequest7, owner: Owner) -> dict[str, Any]:
    if not settings().allows_v7_internal_writes(owner) and any(
        isinstance(
            op,
            (
                EditWorkoutOperation,
                MeasuredWorkoutOperation,
                SupersetWorkoutOperation,
                RoutineOperation7,
            ),
        )
        for op in request.operations
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    results = [accept(owner, op, 7) for op in request.operations]
    context = me(owner, 7)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v7/sync/pull", response_model=PullResponse7)
def get_pull7(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    return pull(owner, cursor, limit, 7)


@app.post("/v7/sync/bootstrap", response_model=BootstrapManifest7)
def post_bootstrap7(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    return bootstrap(owner, request.installation_id, 7)


@app.get(
    "/v7/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage7,
    response_model_exclude_unset=True,
)
def get_page7(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    return snapshot_page(owner, token, page, 7)


@app.get("/v7/sync/bootstrap/validate", response_model=MeResponse7)
def validate7(owner: Owner, token: str) -> dict[str, Any]:
    return validate_snapshot(owner, token, 7)


@app.post("/v7/sync/workout-resolution", response_model=WorkoutResolutionResult)
def resolve_workout_supersets(request: WorkoutResolution7, owner: Owner) -> dict[str, Any]:
    if not settings().allows_v7_internal_writes(owner) and (
        request.command == "keep_local_with_backup"
        or (hasattr(request, "local") and getattr(request.local, "supersets", None))
    ):
        raise HTTPException(426, detail={"code": "upgrade_required"})
    return resolve(owner, request, contract=7)


def require_measured_routines(owner: UUID) -> None:
    if not settings().allows_v7_internal_writes(owner):
        raise HTTPException(426, detail={"code": "upgrade_required"})


@app.get("/v8/me", response_model=MeResponse8)
def get_me8(owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return me(owner, 8)


@app.post("/v8/sync/push", response_model=PushResponse8)
def push8(request: PushRequest8, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    results = [accept(owner, op, 8) for op in request.operations]
    context = me(owner, 8)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v8/sync/pull", response_model=PullResponse8)
def get_pull8(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    require_measured_routines(owner)
    return pull(owner, cursor, limit, 8)


@app.post("/v8/sync/bootstrap", response_model=BootstrapManifest8)
def post_bootstrap8(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return bootstrap(owner, request.installation_id, 8)


@app.get(
    "/v8/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage8,
    response_model_exclude_unset=True,
)
def get_page8(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    require_measured_routines(owner)
    return snapshot_page(owner, token, page, 8)


@app.get("/v8/sync/bootstrap/validate", response_model=MeResponse8)
def validate8(owner: Owner, token: str) -> dict[str, Any]:
    require_measured_routines(owner)
    return validate_snapshot(owner, token, 8)


@app.post("/v8/sync/workout-resolution", response_model=WorkoutResolutionResult)
def resolve_workout8(request: WorkoutResolution8, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return resolve(owner, request, contract=8)


@app.get("/v9/me", response_model=MeResponse9)
def get_me9(owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return me(owner, 9)


@app.post("/v9/sync/push", response_model=PushResponse9)
def push9(request: PushRequest9, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    results = [accept(owner, op, 9) for op in request.operations]
    context = me(owner, 9)
    return {
        key: context[key] for key in ["schema_version", "owner_id", "generation", "erasure_epoch"]
    } | {"results": results}


@app.get("/v9/sync/pull", response_model=PullResponse9)
def get_pull9(
    owner: Owner, cursor: str | None = None, limit: Annotated[int, Query(ge=1, le=100)] = 100
) -> dict[str, Any]:
    require_measured_routines(owner)
    return pull(owner, cursor, limit, 9)


@app.post("/v9/sync/bootstrap", response_model=BootstrapManifest9)
def post_bootstrap9(request: BootstrapRequest, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return bootstrap(owner, request.installation_id, 9)


@app.get(
    "/v9/sync/bootstrap/pages/{page}",
    response_model=SnapshotPage9,
    response_model_exclude_unset=True,
)
def get_page9(owner: Owner, token: str, page: Annotated[int, Path(ge=0)]) -> dict[str, Any]:
    require_measured_routines(owner)
    return snapshot_page(owner, token, page, 9)


@app.get("/v9/sync/bootstrap/validate", response_model=MeResponse9)
def validate9(owner: Owner, token: str) -> dict[str, Any]:
    require_measured_routines(owner)
    return validate_snapshot(owner, token, 9)


@app.post("/v9/sync/workout-resolution", response_model=WorkoutResolutionResult)
def resolve_workout9(request: WorkoutResolution8, owner: Owner) -> dict[str, Any]:
    require_measured_routines(owner)
    return resolve(owner, request, contract=9)
