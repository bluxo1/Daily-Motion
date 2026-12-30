# Daily Motion portfolio showcase

Use this internal build with invited demo accounts and synthetic training data.
It includes routine authoring, active workout editing, holds and carries,
simple supersets, conflict review, account preferences, private workout notes,
history, progress and the offline 3D exercise library. Public Phase 1 and the
remaining [Phase 0 gates](phases.md) are outside this demonstration.

## Prepare the isolated environment

1. Provision a dedicated Supabase project, PostgreSQL database and HTTPS API
   service for the showcase. Follow the [staging runbook](../infra/staging/README.md)
   for asymmetric JWTs, email OTP, SMTP, the restricted runtime role, certificate
   verification and separate migration credentials. Run migrations through
   Alembic head (0010). The existing provisioning script uses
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
   `/readyz` and confirm unauthenticated `/v7/me` returns 401.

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
on a compatible physical Android or signed iOS device. Android emulators and iOS
simulators can use `--debug`. The roughly 301 MB prepared 3D bundle ships inside
the app. Keep showcase distribution internal. The app uses the existing package
identifier, so use a device or test profile reserved for the showcase to avoid
replacing another installed build. Local accounts and protected grants are scoped
to the showcase environment and provider origin.

## Demonstrate on two devices

1. Sign in with an invited email using its OTP. Complete the account preference
   prompt and choose the units and effort scale. Sign in on device B with the
   same account and confirm the preferences are restored.
2. In **Train**, open **My routines**, create a routine with two load/repetition
   exercises and group them into a superset. Save the routine and sync it to B.
3. On A, go offline and start that routine. Record both exercises, add a timed
   hold and a carry through the active workout editor, and record duration and
   distance. Close and reopen the app offline, resume the workout, finish it and
   save a private note. Enable account sync for the note when prompted.
4. Review **History** for the completed session, observations and note. Open
   **Progress** and select one of the recorded load/repetition exercises to
   review source-backed results. In the exercise picker, launch the **3D exercise
   library** and play an exercise animation while offline.
5. Reconnect A and synchronize, then synchronize B. Verify that B can open the
   same completed workout and note, see the observations and load the routine.
   For conflict review, edit the same saved routine on A and B while both are
   offline. Sync A and then B. On B, review both versions and choose **Save both**.
   Sync again and check both plans are visible on A alongside the original
   completed workout.

## Demonstrate privacy

Use a disposable invited account and keep one unrelated workout as a control.
Export the device data while offline, then export account and device data after
sync. Confirm a permanent deletion on device A and synchronize B. The erased
workout and note disappear while the control workout remains visible. Finish
with the account deletion request and its separate email code. Observe the
training erasure result and the pending provider-identity cleanup.
[Privacy workflow and retention details](PRIVACY.md)

## Admission and compatibility audit

| Surface | Showcase behavior |
| --- | --- |
| Mobile startup | `DM_ENVIRONMENT=showcase` selects all four existing routine, structural, measurement and superset capabilities in a debug/profile build. HTTPS and real account verification are required. Release builds, synthetic tokens and the foundation fixture are rejected for this environment. |
| API admission | Only the dedicated environment admits allowlisted verified subjects. Contract 7 admits routine, structural, measured and grouped writes and existing compatible resolution requests. Development/test and staging/production admission rules retain their prior behavior. |
| Sync compatibility | Account initialization uses v1. Preferences and private notes use their existing v4 resources. The showcase selects v7 for training feeds, push, bootstrap and workout resolution. Existing owner guards and receipt/revision checks still apply. |
| Legacy clients | A compatible owner remains readable at its existing floor until a qualifying write commits. Grouped or v7 routine writes can raise the owner floor to 7. Older endpoints then return `upgrade_required` and older clients retain their local pending work. Use v7-capable builds on all demo devices. |
| Offline behavior | A verified local owner can log during transport or credential loss. Existing owner grants, outboxes, conflict branches and restart recovery apply. First sign-in and cross-device updates require connectivity. |
| Access removal | Removing an owner from the allowlist and restarting the service stops API access for that owner. Existing local data can remain available offline until the device is signed out or cleared. An admission denial does not act as account erasure. |

Keep the v7-compatible service and clients available for existing showcase data.
To end the showcase, remove access at the dedicated service and retire its
test data through the operator's established cleanup process. Do not downgrade
an upgraded account or connect the showcase to production data.

## Verification

The [connected harness](../README.md#connected-synchronization-development)
runs the showcase journey with signed synthetic identities, real Flutter HTTP,
file-backed SQLite and restricted-role PostgreSQL. The identity provider and
JWKS discovery are simulated, and the runner uses a loopback HTTP test
connection. Mobile build compilation and this harness complement the two-device
run above. Real OTP delivery, mobile WebView rendering and physical-device
storage and restart qualification require the equipped showcase environment.
