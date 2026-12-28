# Daily Motion pre-push verification

Run these checks on the candidate in a clean worktree. The
[required GitHub workflow](../.github/workflows/verify.yml) is the source
of truth for runner images, tool pins and build targets. Use uv 0.13.0,
Python 3.13.14, Flutter 3.47.7 and Dart 3.13.5. Confirm the versions
before testing. Install dependencies from `uv.lock` and `pubspec.lock`
with the frozen commands below. A lockfile change needs its own review.
When using one workstation, run the API and Flutter jobs serially so Flutter
builds and PostgreSQL initialization do not compete for local disk resources.
On Windows, use the pinned Flutter SDK and task-local cache paths described
in the [workspace setup](../README.md).

## Database and API jobs

Use a fresh loopback-only PostgreSQL 17.7 container. The API fixtures reset
the training and recovery schemas in `daily_motion_test`. Reserve the
port for this container and use only synthetic credentials. Recovery tests
create their own labeled containers and volumes from the same local image
and clean them up at teardown. They need access to a local Docker daemon.

```sh
docker pull postgres:17.7
docker run --rm --detach --name dm-prepush-postgres \
  --publish 127.0.0.1:5432:5432 \
  --env POSTGRES_USER=dm_admin --env POSTGRES_PASSWORD=synthetic-ci-only \
  --env POSTGRES_DB=daily_motion_test \
  --health-cmd 'pg_isready -U dm_admin -d daily_motion_test' \
  --health-interval 5s --health-timeout 3s --health-retries 10 postgres:17.7
docker inspect --format '{{.State.Health.Status}}' dm-prepush-postgres
```

Once the container is healthy, run from the repo root in a shell that stops
on errors, such as Bash with `set -e`. Stop the named disposable container
with `docker stop dm-prepush-postgres` after testing.

```sh
set -e
export DM_TEST_ADMIN_URL=postgresql+psycopg://dm_admin:synthetic-ci-only@127.0.0.1:5432/daily_motion_test
export DM_RUN_CONNECTED=1 DM_RUN_RECOVERY=1 DM_RUN_RECOVERY_V2=1
(cd apps/mobile && flutter pub get --enforce-lockfile)
cd services/api
uv sync --frozen --extra dev
uv run --no-sync python ../../tools/check_secrets.py
uv run --no-sync ruff format --check . ../../tools
uv run --no-sync ruff check . ../../tools
uv run --no-sync mypy --strict src scripts
docker image inspect postgres:17.7 --format '{{.Id}}'
mkdir -p ../../.tools
uv run --no-sync pytest -q --junitxml=../../.tools/python-ci.xml
uv run --no-sync python ../../tools/check_python_results.py ../../.tools/python-ci.xml
uv run --no-sync python -m unittest discover -s ../../tools/tests -p test_python_results.py
uv run --no-sync python scripts/export_openapi.py
git diff --exit-code -- ../../contracts/openapi.json
uv run --no-sync python ../../tools/generate_transport.py
(cd ../../apps/mobile && dart format lib/sync/transport_contract.dart lib/sync/transport_limits.dart)
git diff --exit-code -- ../../apps/mobile/lib/sync/transport_contract.dart ../../apps/mobile/lib/sync/transport_limits.dart
uv run --no-sync python ../../tools/check_docs.py
uv run --no-sync python ../../tools/check_native_config.py
uv run --no-sync python ../../tools/check_mobile_qualification.py
uv run --no-sync python -m unittest discover -s ../../tools/tests -p test_mobile_qualification.py
```

The Python result checker requires zero failures, errors and skips.
The connected harness owns each loopback server, passes scoped synthetic
JWTs to Flutter and checks the exact case roster and completion events.
Teardown requests shutdown, joins the server thread with a deadline and
closes the bound socket. Leave its subprocess timeouts and
acknowledgement, restart and conflict assertions in place. Avoid running
a second Flutter test process against the same mobile build directory.
Recovery fixtures must populate every table covered by their backup
fingerprint, exercise owner isolation with the runtime role and attest
cleanup. When adding a migration, check the fixture's head, populated
table coverage and rollback refusal as well as ordinary migration tests.

## Flutter jobs

From `apps/mobile`, run the common checks on each available runner.

```sh
flutter pub get --enforce-lockfile
dart run build_runner build
git diff --exit-code -- lib/data/database.g.dart
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
```

On Ubuntu 24.04 with Temurin JDK 21 and the Android SDK, mirror the Android
jobs.

```sh
flutter build apk --debug
flutter build apk --profile
flutter build apk --release
flutter build apk --debug -t lib/qualification/routine_prototype.dart
DM_QUALIFICATION_BUILD=1 flutter build apk --debug -t integration_test/native_storage_test.dart
DM_QUALIFICATION_BUILD=1 flutter build apk --profile -t integration_test/durable_save_benchmark_test.dart --dart-define=DM_BUILD_REVISION="$(git rev-parse HEAD)"
```

On macOS Intel with Xcode 26.3 selected, mirror the iOS jobs.

```sh
flutter build ios --debug --no-codesign
flutter build ios --release --no-codesign
flutter build ios --debug --no-codesign -t integration_test/native_storage_test.dart
```

## Expected environment-gated Flutter cases

The ordinary desktop suite reports 46 gated skips on the current baseline.
The API job exercises 43 of those cases with the real loopback FastAPI and
PostgreSQL harness, including workout, routines, preferences, measurements,
conflict resolution and private notes. Use the complete API command above
to exercise that coverage. Never set a fake sync URL to change skip counts.

The other three cases are hosted qualification. Hosted staging sync
requires operator-approved staging API and Supabase configuration and two
isolated synthetic owner sessions. Hosted auth lifecycle and OTP expiry
require the staging provider, controlled delivery inboxes and the operator
OTP bridge. Their flags are `DM_HOSTED_SYNC_QUALIFICATION`,
`DM_HOSTED_AUTH_LIFECYCLE` and `DM_HOSTED_OTP_EXPIRY`. Run them only in
that authorized environment. Follow the [testing policy](TESTING.md) and
[provider evidence](PHASE0_EVIDENCE.md) for scope and prerequisites.
Platform builds and desktop tests do not qualify native behavior on
physical devices. Use GitHub's matching runners for any required build
checks unavailable locally, and report hosted and physical qualification
separately from CI.

Before requesting a merge, confirm the signed PR head matches the verified
commit and all six required push and pull-request checks pass on that head.
Keep the first failure evidence. Rerun only after a correction or after
identifying a runner fault.
