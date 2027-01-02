# Contract 9 showcase readiness

**Decision.** The candidate is ready for isolated deployment preparation.
A live qualified showcase remains blocked on hosted and physical-device
acceptance. Phase 0 stays open.

## Verified application baseline

[PR #68](https://github.com/bluxo1/Daily-Motion/pull/68) merged into main at
`80ac5b1` after its [three required checks](https://github.com/bluxo1/Daily-Motion/actions/runs/53222806563)
passed on the signed head `44079352b46313af7fb004da116fb5dc606ab10c`.
That run reported 821 API passes with zero skips against PostgreSQL 17.7,
including recovery and connected Flutter HTTP. The mobile jobs passed and built
Android and unsigned iOS. The follow-up CI adds a contract 9 Android profile and
unsigned iOS profile control using the checked template.

Local Flutter 3.47.7 on Linux passed 855 tests with 54 gated skips and zero
failures. Analysis, formatting and the four focused configuration/navigation
tests passed. The pinned 3D viewer passed all 11 upstream tests. A loopback
smoke test verified the deployment probe's expected status codes and confirmed
that missing routes and redirects fail the check.

| PRD | Engineering evidence | Live acceptance |
| --- | --- | --- |
| 01-04 | The account stays owner-scoped through sign-out and cached offline use. Invite-only admission, existing-user OTP requests, catalog browsing and bundled viewer startup have automated coverage. | Real OTP delivery, disabled provider signup, denied subject, native secure storage and WebView playback. |
| 05-15 | Routine publication, active workout and drafts, measured sets, supersets, corrections and history have widget and persistence coverage. Contract 9 preserves active and completed session snapshots when a routine is retired. The viewer initializes on demand. | Interruption, one-handed logging, denied notifications, long sessions, cold start and durable-save p95 on both phones. |
| 16-17 | SQLite schema 17 and Alembic 0012 cover tombstones, the owner reader floor and bootstrap. The connected tests cover stale pending edits and owner isolation. The recovery tests exercise PostgreSQL dump/restore and the independent checkpoint fence. Privacy covers owner-scoped export, workout deletion and account retirement. | Live contract 7 and 8 controls, native export, provider cleanup, independent ledger custody and a fenced pre-erasure restore. |
| 18 | Narrow navigation, large text, semantics and reduced-motion regressions cover the implemented surfaces. | TalkBack, VoiceOver, keyboard, back gestures and responsive layouts on the target hardware. |

The [PRD](prd.md), [roadmap](ROADMAP.md) and [completion matrix](MVP_COMPLETION_MATRIX.md)
map each requirement. This audit found no additional application feature required
by the scripted internal journey. The mobile opt-ins, private service template
and CI build target address the deployment and build gaps. Production admission
and signing defaults retain their existing settings.

## Owner handoff

| Owner provides | Required actions |
| --- | --- |
| A dedicated Supabase Free project and operator access | Confirm the project ref, origin and publishable key. Select asymmetric Auth signing, configure email-code templates and disable signup. Provide the project CA and the dedicated database migration login/password in the operator environment. Generate a separate restricted runtime password and URL with TLS verification. |
| An authorized email sender and controlled inboxes | Enter SMTP host, port, username, password and sender in Supabase and check the free quota and configured rate limits. Prepare four invited subjects for the main, isolation, compatibility/deletion and privacy journeys, one verified subject outside the allowlist and one unregistered test address. Supply only admitted subject UUIDs in the API allowlist. Receive and verify OTPs during rehearsal. |
| Linux operator access, private storage and a permitted tailnet | Supply the always-on system, persistent POSIX ledger mount, protected off-host database backup destination, independent ledger custody and an isolated restore target. Generate an independent runtime signing secret and ledger UUID. Join the host and both phones to the tailnet, restrict HTTPS access and provide the Serve origin. Run the provisioner, service probes, restart and fenced restore. |
| One Android 10+ phone and one iPhone on iOS 16+, plus a Mac with Xcode | Reserve both phones for synthetic data. Provide the Android signer used for any same-package update and its password through the signing tool. For iOS, select an authorized development team in Xcode with the phone registered and an appropriate provisioning profile. Use a no-cost development team if it can provision the existing bundle identifier and required entitlements for the device. Cost-free signing depends on the owner's Apple account and device. Install the matching profile builds and run the qualification cases. |
| Operator sign-off | Record revision and binary digests, OTP results, restore evidence, native results and any blockers. Complete provider identity cleanup for the disposable retired account. Approve live access after every showcase gate passes. |

Enter credentials in protected local or provider stores. The phone configuration
uses the private HTTPS origin and the Supabase project origin and publishable
key. Follow the [deployment runbook](../infra/showcase/README.md), the
[build instructions](SHOWCASE.md#build) and the
[two-device checklist](SHOWCASE_DEVICE_CHECKLIST.md).
