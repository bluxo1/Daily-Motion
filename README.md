# Daily Motion

Daily Motion is an offline-first strength and hypertrophy training app for
iOS and Android. Plan a workout, record sets without a connection, then review
what you planned alongside what you performed.

## Project status

**Phase 0 development foundation.** The invite-only portfolio showcase uses
contract 8. Live showcase qualification and public Phase 1 admission remain open.

- **Train.** Build reusable routines, log warm-ups, working sets, holds and
  carries, and reopen a workout with its drafts and rest timer.
- **History and progress.** Compare original targets and recorded values,
  trace progress back to source workouts, and correct or undo a set.
- **Offline and account continuity.** SQLite commits locally before sync.
  Reconnect to reconcile changes explicitly and restore accepted workouts on
  another device. Owner scopes keep drafts and pending writes separate.
- **Exercise library and privacy.** Browse the bundled offline 3D viewer and
  use the showcase-only export and erasure controls.

Start with the [showcase walkthrough](docs/SHOWCASE.md), the
[private deployment runbook](infra/showcase/README.md), or
[architecture](docs/ARCHITECTURE.md). The [PRD completion matrix](docs/MVP_COMPLETION_MATRIX.md)
and [engineering audit](docs/SHOWCASE_ENGINEERING_AUDIT.md) link the current
evidence and external gates. Historical staging and qualification results remain
in [implementation evidence](docs/IMPLEMENTATION.md).

## Repository

```text
apps/mobile/      Flutter, Riverpod, Drift, design and workout modules
services/api/     FastAPI commands, PostgreSQL models, Alembic and fault tests
contracts/        Generated OpenAPI and shared synthetic fixtures
infra/            Local PostgreSQL and operator qualification handoff
docs/             Product, architecture and implementation evidence
```

Flutter is pinned to **3.47.7 / Dart 3.13.5** in `.fvmrc`. Python is pinned to
**3.13.14**, with dependencies in `services/api/uv.lock`; the local database uses
**PostgreSQL 17.7**. Mobile dependencies are locked in `pubspec.lock`.

## Mobile development

With the pinned Flutter SDK and Node.js 24.20.0 on PATH, run from the
repository root:

```sh
python tools/prepare_exercise_viewer.py
cd apps/mobile
flutter pub get --enforce-lockfile
dart run build_runner build
flutter analyze
flutter test
flutter run --dart-define=DM_FOUNDATION_FIXTURE=true
```

The prepared [3D exercise viewer](docs/EXERCISE_VIEWER.md) is packaged as an
offline asset bundle. Run its preparation before the first mobile build or
connected test in each fresh checkout.

The explicit fixture flag enables one synthetic development account and a bench
press session. It supports deliberate set entry, drafts, rest timers, completion,
abandonment and historical corrections. The default build does not permit
unverified workouts. Release builds reject development environment, fixture flags
and synthetic tokens rather than falling back to development authentication.

This workspace also has an ignored SDK at `.tools/flutter`. On this Windows host,
use `.tools\flutter\bin\flutter.bat` from the repository root. The task's Dart
cache and temporary directory are `.tools/pub-cache` and `.tools/temp`, on the
workspace drive; set `PUB_CACHE`, `TEMP` and `TMP` to those absolute paths when
using that SDK here. No global PATH or cache settings were changed.

For the invited-account portfolio build, see the [showcase setup and demo guide](docs/SHOWCASE.md).

## Supabase authentication configuration

Configure a separate Supabase project for each environment, asymmetric ES256/RS256
signing keys, six-digit email OTP templates containing `{{ .Token }}`, provider rate limits
and custom SMTP. SMTP credentials, service keys and database credentials stay in
operator-managed secrets; they never enter mobile configuration. Hosted delivery
and desktop controller behavior now have real staging evidence; native storage
remains unqualified.

Run the real application path with client-safe compile-time configuration:

```sh
flutter run --dart-define=DM_ENVIRONMENT=production \
  --dart-define=DM_SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=DM_SUPABASE_PUBLISHABLE_KEY=sb_publishable_your_client_key \
  --dart-define=DM_API_URL=https://your-api.example.com
```

Use `staging` for the staging project. HTTPS is required; only an explicit debug
`development` configuration permits loopback/emulator HTTP. Do not pass
`DM_ACCESS_TOKEN` or `DM_FOUNDATION_FIXTURE` to a release build.

Email verification calls the supported Supabase SDK, then the API initializes the
verified subject's account/profile idempotently. Sessions and the previously
verified local-owner grant use `flutter_secure_storage`: iOS Keychain with
device-only accessibility and Android protected storage. Default Supabase
SharedPreferences persistence is not used. Authentication failure pauses cloud
work; the cached owner's workouts, history and pending outbox remain available.
The production path creates **no personal sample workouts**. Routine/catalog and
new workout authoring beyond the Phase 0 fixture remain later work.

Explicit sign-out locks the owner's SQLite file and removes cloud credentials,
without deleting pending training. Sign in again to the **same verified account**
to recover and synchronize it. Another account opens a separate database, provider
scope and coordinator. Account disable follows the existing authoritative erasure
policy. See [security](docs/SECURITY.md) and [evidence](docs/IMPLEMENTATION.md).

## API and database checks

The requested **Supabase + Render staging** path is prepared in
[render.yaml](render.yaml) and [the staging runbook](infra/staging/README.md).
It uses separate migration/runtime credentials, verified database TLS and a
database/RLS-aware `/readyz` check. Copy only the four client-safe values from
[the mobile example](infra/staging/mobile.example.json) into an ignored staging
configuration file. Staging is deployed: Supabase Mumbai
`https://pulruylvpehwftwqcvct.supabase.co`, Render Singapore
`https://daily-motion-staging-api.onrender.com`, last verified revision `c5d5414`, Alembic `0003`.
Hosted readiness, restricted role/forced RLS and public authentication-denial
checks pass. Actual recipient SMTP/OTP delivery, distinct A/B identities and two
authenticated desktop Flutter cases now pass. The cases use real Supabase Auth,
Render and PostgreSQL plus local SQLite; controller credentials remain in memory.
They do not qualify phone secure storage, physical process loss or trusted
signing-key rotation. Separate actual elapsed OTP expiry now passes. See
[the hosted functional evidence](docs/evidence/phase0-hosted-auth-flow-2026-10-18.json).
See [hosted evidence](docs/evidence/phase0-hosted-staging-2026-10-14.json) and
[DM-018](docs/DECISIONS.md#dm-018--render-staging-provider-qualification)
for the staging hosting exception; production Cloud Run Mumbai is unchanged.

Install [uv](https://docs.astral.sh/uv/) and start the synthetic database using
[infra instructions](infra/README.md). From `services/api`:

```sh
uv sync --frozen --extra dev
uv run --no-sync ruff format --check .
uv run --no-sync ruff check .
uv run --no-sync mypy src
uv run --no-sync pytest -q
```

Set `DM_TEST_ADMIN_URL` to the dedicated test database before running integration
tests. For the local Compose service, the synthetic development value is
`postgresql+psycopg://dm_admin:local-development-only@127.0.0.1:25432/daily_motion_test`.
Tests rebuild only that database's training schema. Without this variable,
PostgreSQL tests are explicitly skipped; unit tests alone do not qualify sync.

For a configured API, copy `.env.example` to an ignored `.env`, apply Alembic with
separate migration credentials, and provision the restricted runtime role's table
grants. Start with `uv run --no-sync uvicorn daily_motion.main:app --no-access-log`.
Unconfigured authentication and unknown/inactive accounts fail closed. Account
initialization derives identity from the verified JWT and confirms current provider
identity before creating the application account. Set `DM_ENVIRONMENT`,
`DM_SUPABASE_URL`, `DM_SUPABASE_PUBLISHABLE_KEY`, `DM_JWT_ISSUER` and
`DM_JWT_AUDIENCE` as shown in [the API environment template](services/api/.env.example).
Migration `0003` adds the minimal profile and irreversible account-retirement
barrier; apply it before enabling initialization. Normal requests require a
non-owner `NOBYPASSRLS` role; do not run the API with migration credentials.

## Pre-push verification

Follow the [CI verification procedure](docs/CI_VERIFICATION.md) for the complete
API and Flutter suites, generated-code checks, platform builds and environment
requirements.

## Connected synchronization development

Run the actual Flutter HTTP client against signed test JWTs and restricted
PostgreSQL, with `DM_TEST_ADMIN_URL` configured and Flutter on PATH:

```sh
cd services/api
DM_RUN_CONNECTED=1 uv run --no-sync pytest -q -s
uv run --no-sync python scripts/export_openapi.py
uv run --no-sync python ../../tools/generate_transport.py
cd ../../apps/mobile
dart format lib/sync/transport_contract.dart lib/sync/transport_limits.dart
```

The live suite starts a loopback API, verifies JWT signatures through a public
test key, and launches Flutter tests. It uses real SQLite and PostgreSQL rather
than an authentication or database bypass. The account case controls the OTP and
provider-user HTTP boundary while exercising real JWT verification, API account
initialization, RLS and A → B → A file-backed recovery. It does not prove hosted
email delivery. Ordinary `flutter test` explicitly
skips these live cases; the Python runner enables and checks them. On PowerShell,
set `$env:DM_RUN_CONNECTED='1'` before running pytest.

To exercise the debug app with a synthetic Android-emulator identity, set
`DM_DEV_ADMIN_URL` to the local Compose **daily_motion** database's admin URL
(separate from **daily_motion_test**). The setup requires `postgresql+psycopg`,
rejects connection-query parameters and `PGHOSTADDR`/`PGSERVICE`/`PGSERVICEFILE`/
`PGOPTIONS`, and requires no `PGPORT` override when the URL omits its port.
Validation runs before file creation or migrations. Run from `services/api`:

```sh
uv run --no-sync python scripts/development_identity.py
uv run --no-sync uvicorn daily_motion.main:app --env-file ../../.tools/development-sync/api.env --host 0.0.0.0 --no-access-log
```

From `apps/mobile`, run `flutter run --dart-define-from-file=../../.tools/development-sync/mobile.json`.
The ignored files contain a one-hour synthetic user JWT, the server's public
verification key and separate restricted runtime configuration. Flutter receives
only the user JWT, API URL and fixture identity; it receives no database, admin
or signing secret. Use `--mobile-api-url http://127.0.0.1:8000` for a local desktop
client. HTTP is explicitly restricted to loopback/emulator development addresses;
external APIs require HTTPS. Rerunning setup creates a fresh synthetic owner and
requires an API restart. The API rejects this public-key override outside explicit
`development`/`test`; staging and production use trusted JWKS. Hosted OTP delivery,
native secure-storage and release qualification remain separate gates.

[CI](.github/workflows/verify.yml) defines Linux PostgreSQL and Android checks plus
macOS iOS builds. [Remote CI on the audited code checkpoint passed](https://github.com/bluxo1/Daily-Motion/actions/runs/38454815935):
79 Python cases including nine live Flutter HTTP/PostgreSQL cases; 148 ordinary
Flutter cases on Linux and macOS; Android debug/profile/release and unsigned iOS
debug/release compilation. Hardware secure storage, signed iPhone installation,
physical-device durability/accessibility and phone performance remain open.
Android emulator seed/external force-stop/recover and a 200-sample debug benchmark
harness passed. [Raw evidence](docs/evidence/phase0-windows-native-2026-10-13.json)
explicitly records zero physical samples and no qualifying phone p95.

Native configuration can be checked without a phone:

```sh
python tools/check_native_config.py
python tools/check_docs.py
```

Android builds require JDK 21 and the pinned Flutter SDK's platform 36/tooling.
Task-local Android/JDK/Gradle installations are ignored under `.tools/`; set
`JAVA_HOME`, `ANDROID_HOME` and `GRADLE_USER_HOME` for the command process.
`flutter build apk --release` produces an unsigned qualification artifact until
operator-owned signing is configured. Debug/profile builds are internal tests.
iOS native compilation and signed installation require macOS/Xcode. See the
qualification procedure for exact commands, metadata and evidence boundaries.

## Documentation

Markdown remains the specification source of truth.

| Area | Documents |
| --- | --- |
| Session history | [Chronological project memory](docs/MEMORY.md) |
| Product and delivery | [Product](docs/PRODUCT.md), [PRD](docs/prd.md), [Roadmap](docs/ROADMAP.md), [Phase checklist](docs/phases.md) |
| Foundation | [Architecture](docs/ARCHITECTURE.md), [Data model](docs/DATA_MODEL.md), [API](docs/API.md), [Sync](docs/SYNC_PROTOCOL.md), [Evidence](docs/IMPLEMENTATION.md) |
| Experience | [Design](docs/DESIGN_SYSTEM.md), [User flows](docs/USER_FLOWS.md) |
| Intelligence | [ML roadmap](docs/ML_ROADMAP.md), [Predictions](docs/PREDICTION_ENGINE.md), [Assistant](docs/CHATBOT_ARCHITECTURE.md) |
| Trust and quality | [Health](docs/HEALTH_INTEGRATIONS.md), [Security](docs/SECURITY.md), [Testing](docs/TESTING.md), [Review](docs/ADVERSARIAL_REVIEW.md) |
| Conventions | [Decisions](docs/DECISIONS.md), [Contributing](docs/CONTRIBUTING.md), [Rules](docs/rules.md), [Handoff](docs/prompt.md) |

Deliver and qualify offline logging first. Programs, health, import, billing,
predictions and the assistant remain in their later roadmap phases.
