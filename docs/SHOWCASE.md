# Daily Motion portfolio showcase

Use this internal build with invited demo accounts and synthetic training data.
It includes routine authoring, active workout editing, holds and carries,
simple supersets, conflict review, account preferences, private workout notes,
history, progress and the offline 3D exercise library. Public Phase 1 and the
remaining [Phase 0 gates](phases.md) are outside this demonstration.

## Prepare the isolated environment

Use the [operator preflight and zero-cost hosting instructions](../infra/showcase/README.md)
to select a private HTTPS route, provision the separate ledger and rehearse
recovery. No dedicated showcase resources have been provisioned.

1. Provision a dedicated Supabase project, PostgreSQL database and HTTPS API
   service for the showcase. Follow the [staging runbook](../infra/staging/README.md)
   for asymmetric JWTs, email OTP, SMTP, the restricted runtime role, certificate
   verification and separate migration credentials. Run migrations through
   Alembic head (0012). The existing provisioning script uses
   `DM_ENVIRONMENT=staging` in the operator process. Confirm the dedicated
   showcase project ref before running it and keep the showcase allowlist out
   of that operator process.
2. Pre-create or invite demo users in the dedicated Supabase project. Use the
   provider's user UUIDs in the API allowlist and restrict provider signups to
   the intended cohort. Email OTP still verifies current provider identity on
   first setup. An email address or client build setting cannot grant admission.
3. Set `DM_ENVIRONMENT=showcase` and `DM_SHOWCASE_OWNER_IDS` on the dedicated API.
   The latter is a nonempty JSON array of authenticated subject UUIDs. For
   example, use `["10000000-0000-4000-8000-000000000001"]` as a format reference
   and substitute the dedicated project's real demo user IDs.
4. Configure the API's `DM_SUPABASE_URL`, `DM_SUPABASE_PUBLISHABLE_KEY`,
   `DM_JWT_ISSUER` (project origin plus `/auth/v1`), `DM_JWT_AUDIENCE=authenticated`,
   `DM_DATABASE_URL` (restricted login with `sslmode=verify-full` and
   `sslrootcert`) and independent `DM_SYNC_SIGNING_KEY` through the normal hosted
   configuration. Keep admin credentials outside the service. Check
   `/readyz` and confirm unauthenticated `/v7/me` returns 401. Check `/v8/me`
   the same way before using the measured targets build.

5. Provision the separate POSIX erasure ledger and set
   `DM_SHOWCASE_ERASURE_LEDGER_DIR` and `DM_SHOWCASE_ERASURE_LEDGER_ID` before
   starting the API. Follow the [privacy setup](PRIVACY.md#independent-erasure-checkpoints)
   for durable storage, access and restart behavior. Readiness requires the
   ledger identity.

## Build

Copy [the client template](../infra/showcase/mobile.example.json) to ignored
`.tools/showcase/mobile.json` and fill in the dedicated HTTPS origins and
publishable key. Use the pinned Flutter SDK, Python 3.13.14 and Node.js 24.20.0.
From the repository root:

```sh
python tools/prepare_exercise_viewer.py --upstream-checks
cd apps/mobile
flutter pub get --enforce-lockfile
flutter build apk --profile --dart-define-from-file=../../.tools/showcase/mobile.json
```

Use `flutter run --profile --dart-define-from-file=../../.tools/showcase/mobile.json`
on a compatible physical Android or from a Mac with a registered iPhone and
the approved iOS development signing team in `ios/Runner.xcworkspace`. Use
`flutter build ios --profile --no-codesign` with the same config for unsigned
compilation evidence. Android emulators and iOS simulators can use `--debug`.
The roughly 301 MB prepared 3D bundle ships inside
the app. Keep showcase distribution internal. The app uses the existing package
identifier, so use a device or test profile reserved for the showcase to avoid
replacing another installed build. Local accounts and protected grants are scoped
to the showcase environment and provider origin.

The client template selects contract 8 with `"DM_MEASURED_ROUTINE_TARGETS": true`.
Use it with the migrated showcase API for planned hold and carry targets.
Install this build on both devices before submitting the first measured routine.
An accepted contract 8 write can advance the account's minimum reader version.
Keep compatible builds available for every installation on that account. Make
the contract 7 control build from a separate ignored configuration with the
flag set to `false` and a separate test installation.

## Demonstrate on two devices

1. Sign in with an invited email using its OTP. Complete the account preference
   prompt and choose the units and effort scale. Sign in on device B with the
   same account and confirm the preferences are restored.
2. In **Train**, open **Exercise library** to search curated or private definitions
   and inspect holds and carries. Open the **3D exercise library** from the
   catalog app bar. Return to **Train**, open **My routines**, and create a routine
   with two load/repetition exercises. Group them into a superset, save the
   routine, and sync it to B.
3. On A, go offline and start that routine. Record both exercises, add a timed
   hold and a carry through the active workout editor, and record duration and
   distance. Close and reopen the app offline, resume the workout, finish it and
   save a private note. Enable account sync for the note when prompted.
4. Review **History** for the completed session, observations and note. Open
   **Progress** and select one of the recorded load/repetition exercises to
   review source-backed results. Return to **Train** and play a 3D animation
   from the exercise library while offline.
5. Reconnect A and synchronize, then synchronize B. Verify that B can open the
   same completed workout and note, see the observations and load the routine.
   On A, undo one recorded set while leaving another attempted set. Sync both
   devices and check that the affected set is unperformed in the completed
   workout and that its result has disappeared from applicable progress views.
   For conflict review, edit the same saved routine on A and B while both are
   offline. Sync A and then B. On B, review both versions and choose **Save both**.
   Sync again and check both plans are visible on A alongside the original
   completed workout.

For standalone deletion, set `"DM_ROUTINE_DELETION": true` in the ignored
showcase configuration and install matching profile builds on both phones.
Keep the checked example and a separate control build on contract 8. Visit
[the routine deletion qualification steps](SHOWCASE_DEVICE_CHECKLIST.md#qualify-standalone-routine-deletion)
before demonstrating deletion on an invited account.

With the measured targets build, add a plank and carry to a saved routine with
targets of `0.750 min` and `0.040 km`. Start it offline, record a hold in seconds
and a partial carry in metres, and skip a set with a target. Finish the session,
then edit the routine targets and sync. On both devices, open the original
workout from **History** and check its **Planned** and **Recorded** rows. Check
the same rows from **Progress** → **Source history**, and correct one recorded
value while checking both views still show the original target.

## Demonstrate privacy

Use a disposable invited account and keep one unrelated workout as a control.
From **Account options**, open **Privacy**. Export the device data while
offline, then export account and device data after sync. Confirm a permanent
deletion on device A and synchronize B. The erased workout and note disappear while the control workout remains visible. Finish
with the account deletion request and its separate email code. Observe the
training erasure result and the pending provider-identity cleanup.
[Privacy workflow and retention details](PRIVACY.md)

## Admission and compatibility audit

| Surface | Showcase behavior |
| --- | --- |
| Mobile startup | `DM_ENVIRONMENT=showcase` selects all four existing routine, structural, measurement and superset capabilities in a debug/profile build. HTTPS and real account verification are required. Release builds, synthetic tokens and the foundation fixture are rejected for this environment. |
| API admission | The dedicated environment admits allowlisted verified subjects. The showcase mobile OTP request signs in existing provider users. The provider must disable self-registration independently. Contracts 7 and 8 use the same owner allowlist. |
| Sync compatibility | Account initialization uses v1. Preferences and private notes use v4. Training feeds, push, bootstrap and workout resolution use v7 by default. The measured targets build selects v8 under the same verified, allowlisted owner guard. |
| Legacy clients | A qualifying write can raise the owner's minimum contract to 7 or 8. Older endpoints return `upgrade_required` and those clients retain their local pending work. |
| Offline behavior | A verified local owner can log during transport or credential loss. Existing owner grants, outboxes, conflict branches and restart recovery apply. First sign-in and cross-device updates require connectivity. |
| Access removal | Removing an owner from the allowlist and restarting the service stops API access for that owner. Existing local data can remain available offline until the device is signed out or cleared. An admission denial does not act as account erasure. |

Keep the service and clients compatible with the highest contract used by each account.
To end the showcase, remove access at the dedicated service and retire its
test data through the operator's established cleanup process. Do not downgrade
an upgraded account or connect the showcase to production data.

## Readiness audit

The [engineering audit](SHOWCASE_ENGINEERING_AUDIT.md) maps the post-PR65 review
to implementation and tests. Run the [device checklist](SHOWCASE_DEVICE_CHECKLIST.md)
on the exact signed candidates and retain the operator evidence before a live demo.

The [PRD](prd.md) defines the account-to-progress journey and the
[roadmap](ROADMAP.md) separates it from public release qualification. The
showcase review starts from the core flows in the merged application.

| Journey | Evidence and boundary |
| --- | --- |
| Onboarding and account continuity (PRD-01 through PRD-03) | Account and preference tests exercise OTP UI, first setup, cached owner access and account isolation. The connected runner uses signed test identities. Rehearse OTP delivery and setup on the dedicated showcase before presenting it. |
| Browse exercises and open the offline viewer (PRD-04) | The Train entry opens the existing catalog without starting a session. The narrow-layout navigation test covers search, return and viewer entry. Bundle/server tests cover local assets; the [viewer evidence](EXERCISE_VIEWER.md) records the upstream browser smoke test. Verify WebGL playback in the native WebView on the demo device. |
| Create, run and finish a workout (PRD-05 through PRD-14) | Routine activation, active edits, measured sets, supersets and corrections have widget, persistence and connected coverage. Use **Undo recorded set** on a recorded set and confirm to return it to unperformed. Completed workouts keep their status and at least one attempted set. Update a reusable plan separately in **My routines** after an in-session substitution. |
| History and progress (PRD-15) | History and Progress source detail compare the workout snapshot with the recorded outcome. Comparable load, rep, hold duration and carry distance charts link to source workouts. |
| Sync and conflict review (PRD-16) | Connected tests use Flutter HTTP, file-backed SQLite and restricted PostgreSQL for offline operations, retry, bootstrap and explicit routine/workout conflict decisions. Rehearse the contract 8 flow on both phones and run the contract 7 reader control on a disposable owner. |
| Export and deletion (PRD-17) | The connected privacy journey covers owner isolation, stale-peer correction, account export and permanent erasure. The [privacy guide](PRIVACY.md) covers independent checkpoints and operator cleanup. Verify the native save destination and actual backup/ledger custody in the target environment. |
| Accessibility and navigation (PRD-18) | The showcase navigation check exercises 320 logical pixels and 200% text. Account actions leave room for screen titles, and privacy feedback stays with its action. Native VoiceOver/TalkBack, keyboard, gestures and reduced-motion behavior require device testing. |

The post-PR #63 audit found no additional training feature required for the
scripted internal showcase. Remaining gates are the isolated provider, contract
8 API and durable ledger, signed device installs and the full
[physical-device checklist](SHOWCASE_DEVICE_CHECKLIST.md). Plan one to two
working days for qualification after the host, accounts and devices are ready.
Public release remains separately gated.

## Verification

The [connected harness](../README.md#connected-synchronization-development)
runs the showcase journey with signed synthetic identities, real Flutter HTTP,
file-backed SQLite and restricted-role PostgreSQL. The identity provider and
JWKS discovery are simulated, and the runner uses a loopback HTTP test
connection. Mobile build compilation and this harness complement the two-device
run above. Real OTP delivery, mobile WebView rendering and physical-device
storage and restart qualification require the equipped showcase environment.


### Qualification record

The application baseline for release preparation is `d416e07`, including
contract 8 history on `main`. Real SMTP delivery, deployed settings/grants,
hosted backups and ledger recovery, signed iOS installation and physical-device
cases remain open. The earlier staging service and results below do not qualify
the dedicated showcase. The status remains **no-go for a live showcase**
until the operator and device checklist passes.

### Earlier qualification record

The audited application revision is `e03ac9245b1148467a206e4df907d8d9fe449091`.
Its Git tree `9e43510d53fc33662738dc1962403205e4a5cdec` matches the tested
PR #58 head `346e747`. All three required jobs passed. The API job reported
799 passes with zero skips, including PostgreSQL recovery and signed synthetic
Flutter HTTP cases. Both mobile jobs passed, including the narrow showcase
navigation case and native compilation.
[PR #58 checks](https://github.com/bluxo1/Daily-Motion/pull/58/checks)

A fresh Linux run with disposable PostgreSQL 17.7 passed 662 tests and
skipped 137 environment-gated cases. The local run was separate from the
zero-skip CI run. Nine focused Flutter tests passed locally with the showcase
preset, and Flutter analysis passed. Repository checks confirmed Alembic head
`0010`, unchanged generated API contracts, static native configuration and
the credential scan.
The hosted service, database grants and certificate were not inspected.

The Android profile APK built locally from that revision with Flutter 3.47.7,
Dart 3.13.5, Node.js 24.20.0 and JDK 21.0.12.1. It uses the checked-in client
placeholders. A demo install requires a rebuild with authorized client
configuration and a new checksum.

- Size: 261,442,086 bytes
- SHA-256: `cb339b6e4aa24cfe97499a05883b3c99a94778e21230a356ab6f1a2f034481b0`
- Android APK Signature Scheme v2 verification passed.
- All 11 upstream viewer tests passed. All 2,990 packaged
  viewer files matched the prepared bytes, including the catalog of 680
  exercises and all 1,360 clips.

| Area | Qualification result |
| --- | --- |
| Hosted admission | Code and runbook reviewed. The dedicated service requires HTTPS, asymmetric Supabase Auth, restricted PostgreSQL access with `sslmode=verify-full`, Alembic head `0010`, allowlisted subjects, contract 7 and an independent, durable POSIX erasure ledger. No dedicated endpoint, disposable identities, ledger mount or operator authorization were supplied for a live check. |
| Training and conflict rehearsal | The synthetic connected suite exercises account initialization, preferences, plans and supersets, measured sets, offline logging and restart, notes, history/progress, sync and routine conflict review. Real OTP, same-account installation on two devices and the live end-to-end rehearsal remain unexecuted. |
| Privacy rehearsal | The synthetic suite exercises both export scopes, workout erasure with a stale peer and account retirement. Native document saving, provider cleanup and the hosted ledger/backup procedure remain unexecuted. |
| Native 3D and accessibility | Bundle checks and Flutter widget evidence cover assets, navigation and large text. No supported device session was available for offline WebView playback, native accessibility, or hardware storage and process-restart acceptance. |

**Decision: no-go for a qualified live internal demonstration.** Resume with
an authorized, isolated showcase deployment, disposable invited accounts and
two supported device sessions. Use the [device procedures](DEVICE_QUALIFICATION.md)
and both rehearsal scripts above. Record device model, OS, build digest and the
result of each case. Public qualification remains separate.
