# Showcase engineering audit

Scope is the invited contract 8 portfolio journey after PR #65 on `2c7e903`.
The [PRD](prd.md) and [completion matrix](MVP_COMPLETION_MATRIX.md) define the
feature and public-release boundaries. Walk the candidate using the
[showcase guide](SHOWCASE.md) and record live cases using the
[device checklist](SHOWCASE_DEVICE_CHECKLIST.md).

| Area | Reviewed behavior and evidence | Remaining qualification |
| --- | --- | --- |
| Identity and owner isolation, PRD-01–03 | Existing-user showcase OTP requests, server-side allowlist, owner-specific local stores, sign-out drain, and restricted PostgreSQL roles. See [auth tests](../apps/mobile/test/auth_provider_test.dart), [showcase admission](../services/api/tests/test_showcase.py), and [database isolation](../services/api/tests/test_routine_hardening.py). | Dedicated provider, delivered OTP, hosted restricted role, and native protected-store isolation. |
| Train and history, PRD-04–15 | Routine snapshots, deliberate local acknowledgements, rest clock, outcome handling, immutable planned-versus-recorded history and linked progress. See [fault and navigation regressions](../apps/mobile/test/multi_exercise_fault_test.dart) and [history semantics](../apps/mobile/test/workout_history_targets_test.dart). | Verify actual phone rest alerts, interruption and process restart, and the physical durable-save latency target. |
| Sync and recovery, PRD-16 | Durable revisions and frozen receipts, explicit conflict preservation, staged bootstrap, owner floor and stale restore fences. See [contract 8 restore](../services/api/tests/test_routine_measurements_connected.py), [recovery](../services/api/tests/test_recovery.py) and [routine fault and volume tests](../services/api/tests/test_routine_connected.py). | Hosted two-phone sync and conflict rehearsal, a contract 7 peer control, and operator-owned backup validation. |
| Privacy, PRD-17 | Scoped export and separate permanent erasure with independent checkpoints. Showcase readiness now rejects a recognized ledger directory when the process lacks write or search access. The periodic probe does not write a checkpoint. See [privacy cases](../services/api/tests/test_privacy.py) and [showcase readiness](../services/api/tests/test_showcase.py). | Qualify actual mount durability and an isolated pre-erasure backup restore, plus native file export and provider account cleanup. |
| Startup, history reads and the viewer | Verified startup renders the account shell before foreground refresh. The 100-workout regression bounds history query round trips. The viewer initializes on demand, serves route-scoped bundled assets and returns HTTP 500 if an asset read throws. Removed the unused Cupertino icon package. See [history reads](../apps/mobile/test/history_read_test.dart) and [viewer loopback tests](../apps/mobile/test/exercise_viewer_server_test.dart). | Measure native rendering and offline playback, start-up and scrolling on the demo phones. |
| Navigation, accessibility and native builds, PRD-18 | Narrow-layout and semantics coverage, existing Android profile and unsigned iOS CI builds, and static backup, transport and platform-navigation guards. See [showcase navigation](../apps/mobile/test/showcase_navigation_test.dart) and [native configuration check](../tools/check_native_config.py). | Signed iPhone installation, Android install on the target hardware, TalkBack/VoiceOver, large text, gestures and reduced motion. |

The two fixes are covered by focused regressions. The viewer test supplies a
failing asset bundle and verifies that the request returns 500 while a second
asset still loads. The readiness test denies write access for a correctly
identified ledger directory and expects a sanitized 503 while liveness remains
available. These probes do not establish native WebView behavior or the
durability of a managed filesystem.

No migration, API contract, account admission, or signing changes are required
for this candidate. The [private deployment preflight](../infra/showcase/README.md)
and the device checklist remain the decision gates for a live showcase.
