# Contract 9 showcase deployment preflight

Use synthetic training data and disposable invited accounts. Record the candidate
commit, dedicated provider project, deployment ID and the operator responsible for
the database, backup and ledger. Keep credentials and inbox contents private.

## Select a zero-cost host

Use a dedicated Supabase Free project for PostgreSQL and Auth, an existing
always-on Linux host, a persistent POSIX filesystem mount for the erasure ledger
and Tailscale Personal with Serve. Host sleep, outage and tailnet connectivity
affect availability. Use a protected backup store outside Supabase and keep the
ledger independently of database backups. Supabase's default SMTP is limited to
project team addresses. For other invitees, configure an existing authorized
sender or an approved free SMTP quota and verify its limits.

[Tailscale Personal](https://tailscale.com/pricing) |
[Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve) |
[Supabase pricing](https://supabase.com/pricing) |
[Supabase SMTP](https://supabase.com/docs/guides/auth/auth-smtp)

An OCI Always Free Linux instance in the account's home region is an alternative
if eligible capacity and a separate persistent block volume are available. Check
the combined boot/data allowance, keep the tenancy on its free plan and account
for idle instance reclamation. Stop if the complete deployment would incur a
charge. [OCI Always Free limits](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm)

## Prepare the isolated services

1. In the dedicated Supabase project, configure asymmetric JWT signing,
   six-digit email OTP, SMTP and recipient rate limits. Disable self-registration
   and pre-create invited subjects for the main journey, isolation, compatibility
   and privacy erasure. Create one verified subject outside the API allowlist and
   reserve one unregistered address for the signup control.
   [Provider procedure](../staging/README.md#provisioning-order)
2. From a separate operator checkout of the candidate, install the frozen
   development dependencies. Supply the dedicated project, TLS CA, restricted
   runtime and migration credentials through the protected staging-style
   operator environment. From `services/api`, run
   `uv run --no-sync python scripts/provision_staging.py --confirm-project-ref PROJECT_REF`.
   Repeat with `--verify-only` using the runtime URL and no admin credentials.
   Confirm head `0012`, restricted grants, forced RLS and owner isolation. Use
   the Supabase direct connection or session pooler with `sslmode=verify-full`.
3. On Linux, create the dedicated system user and group `dm-showcase`. Check
   out the approved revision under `/opt/daily-motion-showcase`. Install the
   pinned Python and uv, then run `uv sync --frozen --no-dev` from
   `services/api`. Ensure the service account can read and execute the checkout,
   venv and interpreter. The unit uses `ProtectHome=yes`. Install any uv-managed
   interpreter under a system-accessible path before creating the venv. Keep
   the checkout and interpreter read-only to the service account.
4. Mount the dedicated ledger filesystem at `/srv/daily-motion-ledger` and
   persist its mount configuration. Confirm the expected source with
   `findmnt --mountpoint /srv/daily-motion-ledger`. Give the service user
   ownership and mode `0700` on the mounted directory. On a new, empty ledger
   initialize the identity once with
   `sudo -u dm-showcase sh -c 'umask 077; set -C; uuidgen > /srv/daily-motion-ledger/ledger-id'`.
   Reuse that identity after restarts and maintain a separately protected copy
   of the current ledger. [Ledger behavior](../../docs/PRIVACY.md#independent-erasure-checkpoints)
5. Install [the runtime environment example](runtime.env.example) as
   `/etc/daily-motion-showcase/runtime.env`, owned by root with mode `0600`.
   Fill in the runtime-only values using the approved secret store. Make the
   project CA certificate readable by `dm-showcase`. The operator uses
   `DM_ENVIRONMENT=staging` for provision and verify-only. The runtime uses
   `DM_ENVIRONMENT=showcase`, the dedicated allowlist and the ledger identity.
   Keep database admin, SMTP and provider admin credentials out of the unit.
6. Install [the systemd unit](daily-motion-showcase.service) from the checkout
   root and verify loopback readiness before exposing the private route.

   ```sh
   sudo install -m 0644 infra/showcase/daily-motion-showcase.service /etc/systemd/system/
   sudo systemd-analyze verify /etc/systemd/system/daily-motion-showcase.service
   sudo systemctl daemon-reload
   sudo systemctl enable --now daily-motion-showcase.service
   bash infra/showcase/probe.sh http://127.0.0.1:8000
   ```

   The unit requires the ledger mount at startup and runs one writable instance
   with one loopback worker. The probe checks readiness and unauthenticated
   routes without sending credentials or following redirects. Readiness checks
   ledger identity and permissions. The restore drill exercises fsync, restart
   durability and backup independence.
7. Join the host and both phones to the authorized tailnet. Configure tailnet
   policy to allow only the rehearsal users to access the host's HTTPS port.
   On the dedicated host run `sudo tailscale serve --bg 8000` and complete the
   HTTPS prompt. Leave Funnel disabled. Get the HTTPS origin from
   `tailscale serve status`. Run
   `bash infra/showcase/probe.sh https://HOST.TAILNET.ts.net` from an authorized
   peer and verify an outside peer cannot connect. Use the Serve origin and
   client-safe Supabase settings in the ignored copy of the
   [mobile template](mobile.example.json).

## Probe and rehearse before opening the showcase

| Check | Evidence to record |
| --- | --- |
| Live candidate | Confirm the deployed revision, TLS, `/healthz` and `/readyz` at 200, and `/v7/me`, `/v8/me` and `/v9/me` at 401 without a token. |
| Invited admission | Record delivery and verification of an actual OTP, rejection of an invalid and expired code, and successful initialization and `/v9/me` for the invited owner. The verified owner outside the allowlist gets 403 `showcase_access_denied`. The unregistered test address creates no user. Record results without addresses, tokens or codes. [Email OTP](https://supabase.com/docs/guides/auth/auth-email-passwordless) |
| Older readers | Use the compatibility owner. Open on contract 7 before making a contract-8 measured routine write. Verify the old client gets 426 `upgrade_required` and keeps its pending work. After an accepted contract-9 deletion, repeat with a previously verified contract 8 install and verify a separate unadvanced owner still syncs on 8. |
| Device and privacy readiness | Complete the [physical-device checklist](../../docs/SHOWCASE_DEVICE_CHECKLIST.md) with signed binaries. Verify native export, OTP-confirmed account erasure, operator provider cleanup and the restore drill below. |

## Back up and rehearse restore

1. On Supabase Free, schedule logical exports through the
   [Supabase CLI backup procedure](https://supabase.com/docs/guides/platform/backups).
   Verify roles, schema and data coverage and document separate recovery for
   provider settings and objects outside the export. Keep protected copies off
   the database service and record retention, custody and expected recovery
   time. Maintain a separately protected, current copy of the ledger.
2. Use a disposable invited owner and an unrelated control. Accept synthetic
   workouts and a routine, then take a pre-erasure backup. Permanently erase a
   workout and retire a routine through contract 9. Verify peer convergence and
   checkpoint publication. Pause writes before copying the current ledger.
   Restart the live unit with the same mount and check that the erased data
   stays unavailable.
3. Restore the earlier database into a disposable, network-isolated target
   using the [recovery runbook](../RECOVERY.md). Before executing any
   restore-timeline SQL, run the candidate against that database and a separate
   copy of the latest ledger. Use an operator-only loopback route to check the two
   owners. The affected owner must get HTTP 503 `privacy_checkpoint_unverified`
   and the unrelated owner must remain accessible. This comparison uses the
   restored epochs as stored in the archive. The timeline-fence SQL advances
   those epochs and requires separate reconciliation before any activation.
   Keep the restored target isolated and shut down the verification instance
   after the exercise. Record backup fingerprint, duration, mount/ledger
   continuity and both outcomes. Preserve both stores and all current checkpoints.

If deployment needs to pause, close access at the dedicated service. Keep the
service image and clients for the highest reader floor in use and retain the
database, ledger and recovery fence. Migration `0012` requires a forward fix
after routine retirement.
