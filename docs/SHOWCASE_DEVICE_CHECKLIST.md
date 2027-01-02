# Private showcase device qualification

Use the approved isolated deployment, synthetic data, two supported physical
devices and a separate disposable deletion account. Cover Android with TalkBack
and iOS with VoiceOver. Record each result as pass, fail or blocked per device.
Record the model, OS build, app mode and SHA-256, candidate commit, API deployment
ID, clock/network conditions, failure details and evidence location. Keep OTPs,
tokens, private notes and exported payloads out of the qualification record.

## Prepare and install the signed Android candidate

1. Use the candidate Git revision with all required checks green. Build from
   `apps/mobile` against the authorized, ignored configuration using
   `flutter build apk --profile --dart-define-from-file=../../.tools/showcase/mobile.json`.
   The normal profile signing path is for internal installs. Keep that signer
   consistent across Android installs and follow-up builds. Use approved operator
   signing when the rehearsal requires a different signer. Store the key with
   the operator, outside the workspace, and enter its password at the tool
   prompt. Keep release signing policy separate.
2. Use Android SDK Build Tools `apksigner verify --verbose --print-certs APK`
   on the exact file delivered for installation, then record its SHA-256 and
   signer certificate fingerprint. On Windows, use `Get-FileHash -Algorithm SHA256`.
   A profile APK built from the public example configuration is a local build
   control. Rebuild it with private HTTPS endpoints before phone sign-in.
3. On the reserved phone, enable USB debugging, connect the device and approve
   the workstation prompt. Confirm the serial using `adb devices -l`, then
   use `adb -s SERIAL install APK`. Use `adb -s SERIAL install -r APK` only
   for an intended same-signer update. If the installed package has a different
   signer, stop and use a clean test phone or obtain the matching signer. An
   uninstall discards local test data and pending work. Confirm the candidate
   opens on the phone, join the authorized tailnet and record the install result.
   [Android signing](https://developer.android.com/tools/apksigner) · [Android installation](https://developer.android.com/tools/adb)

Use the signed iOS profile path in the [showcase guide](SHOWCASE.md#build).
Pairing one Android and one iPhone covers both accessibility platforms. Record
each unavailable platform as blocked.

## Execute the two-device run

Use the same invited owner for the sync and recovery cases. Reserve another
owner for isolation and an independent disposable account for erasure. Keep
the compatibility owner separate. Use an existing verified install for each
older-reader test so pending work and the compatibility response are observable.

| Case | Procedure and acceptance |
| --- | --- |
| Install and sign in | Install the matching contract 9 profile candidates. Verify an invited email receives a code, completes preferences, and restores them on the second phone. Exercise incorrect and expired codes and resend. Confirm a forbidden account sees no training data. |
| Account isolation | Create one pending offline workout under A, sign out, sign in as B and confirm A's workouts, notes, drafts and pending changes are unavailable. Return to A and confirm the original pending work remains. |
| Offline durability | In airplane mode, save a measured routine, start it, enter an unsaved draft, record a set, and terminate the process immediately after the app acknowledges a second save. Reopen offline. Confirm each acknowledged set appears once, the draft remains unperformed, and the workout is resumable. Repeat across suspend and device reboot. |
| Timer and notifications | Deny reminders, log another set, background and reopen. Verify saved work remains and timer state or time uncertainty is shown accurately. Exercise a clock or timezone change and complete the workout offline. |
| Measured routine history | Record a seconds result for a minutes target and a partial metres result for a kilometres target. Skip a set. Finish, modify the original routine and sync. The original planned values, actual values, units, statuses and source links survive on both phones. Correct an actual and undo a different set with remaining attempted work. |
| Sync retry and conflict | Drop connectivity during a sync, retry, and check the workout and journal for duplicates. Make conflicting edits to one routine on both devices and resolve explicitly. Bootstrap a cleared test install and confirm accepted results. Run the [contract 7 and 8 controls](../infra/showcase/README.md#probe-and-rehearse-before-opening-the-showcase) against a separate disposable owner. |
| Export and erasure | Export device data offline and account/device data online to the native save destination. Check owner scope, pending scope, measurements and notes with synthetic data. Permanently erase one workout with the peer offline, reconnect and confirm it stays erased while an unrelated control stays accessible. Request account deletion with new OTP, verify denial after retirement, and record operator provider cleanup separately. |
| Offline 3D library | After installation and invited setup, disable the network and cold-start. Open Exercise library, search, open the 3D viewer and play a clip. Confirm WebView rendering, equipment assets and playback controls work. Repeat after process restart. |
| Accessibility and navigation | With VoiceOver/TalkBack, verify reading and focus order through Train, History, Progress, set correction and Privacy. At 200% text or the nearest OS setting, verify no clipping, visible keyboard actions, 48-logical-pixel app controls and spoken units/status. Test reduced motion, larger contrast settings, and platform back/gesture alternatives while a draft is open. |
| Performance and backup | Follow the [native qualification procedures](DEVICE_QUALIFICATION.md) for profile saves, p95, native secure storage and platform backup/restore. Keep the offline and active-sync timings separate. Record backup restore outcomes and confirm account grants and pending owner data are not transferred through unsupported backup paths. |

## Qualify standalone routine deletion

Run this separately with two contract 9 profile builds and disposable invited
accounts. Finish the contract 8 compatibility control before accepting a
routine deletion on the control owner.

1. Save and synchronize a routine with minutes and kilometres targets. Start a
   workout from it. Also finish a separate workout from the same routine and
   record its history, source links, original targets and progress entries.
2. Put A in airplane mode. With the screen reader and large text enabled, open
   the labeled delete control and cancel once. Confirm the routine stays visible.
   Confirm deletion, cold-relaunch offline and check the routine is hidden, the
   pending message is announced and the active workout is resumable.
3. Edit the routine on B and synchronize B before reconnecting A. On A, verify
   the conflict names B's latest routine and requires an explicit decision.
   Exercise **Keep routine** first, then repeat and choose **Delete latest version**.
4. Queue an edit offline on B before it receives the deletion. Reconnect and
   verify its saved routine and stale pending edit disappear after bootstrap.
   Confirm the routine remains absent after a fresh install. Verify another
   invited owner retains its own routines and sees no retired account data.
5. Resume and finish the active workout, verify both workouts and personal
   records on both devices, and check that the original units and observations
   survived. The contract 8 control for this owner must show
   `upgrade_required` and retain its local pending work. Verify the same build
   can still synchronize an unrelated account that has not retired a routine.
6. Repeat the fenced database restore rehearsal with a backup taken before
   routine deletion and the independent ledger kept at its post-deletion state.
   Confirm the restored owner is fenced and an unrelated owner stays available.

Run privacy erasure only on the disposable account. Stop the live showcase if
any acknowledged set disappears, duplicate work appears, owner data crosses
accounts, an older client passes its compatibility fence, or an erased payload
returns. Record the evidence and keep the affected target isolated.
