# Contract 8 showcase deployment preflight

Use disposable invited accounts and synthetic training data. Record the candidate
commit, the dedicated provider project and service, the deployment ID, and the
operator responsible for the database and ledger. Keep credentials and inbox
contents out of the evidence record.

## Zero-cost hosting choices

**Recommended for two-device rehearsal** uses a dedicated Supabase Free project,
an existing always-on Linux host with private persistent local storage, and
Tailscale Personal with Serve for HTTPS. This path needs no public app endpoint.
The host and both phones must be in the permitted tailnet. Host outages, sleep
and VPN availability affect reachability. Supabase Free needs an outside backup
process, and the default SMTP service is limited to project team addresses. Use
an existing authorized SMTP account or an approved free SMTP quota for other
recipients. Confirm sender limits before inviting anyone.
[Tailscale Personal](https://tailscale.com/pricing) · [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve) · [Supabase pricing](https://supabase.com/pricing) · [Supabase SMTP](https://supabase.com/docs/guides/auth/auth-smtp)

**Cloud-hosted alternative** uses an OCI Always Free Linux instance in the
account's home region with a separate Always Free block volume for the ledger,
paired with the same Supabase and Tailscale setup. Use only resources explicitly
labelled Always Free, confirm the boot and data volumes fit the combined
allowance, and leave the tenancy unupgraded. Capacity can be unavailable, and
idle instances can be reclaimed. Keep an independently protected ledger copy
and qualify remount/restart before the demo. Stop if eligible capacity or a
zero-cost plan is unavailable. [OCI Always Free limits](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm)

For either host, perform the following steps after the provider setup below:

1. Install the repository's pinned Python and uv on Linux. Check out the approved
   commit in a directory readable by a dedicated service user and run
   `uv sync --frozen --no-dev` under `services/api`. Run the provisioner from a
   separate operator checkout with development dependencies and operator-only
   credentials. Use `python scripts/provision_staging.py --confirm-project-ref PROJECT_REF`
   from `services/api`, then repeat with `--verify-only` and the runtime URL only.
2. Mount the ledger volume before first startup. Create a private directory on
   that volume owned by the service user, mode `0700`. As that user run
   `umask 077` and `uuidgen > /srv/daily-motion-ledger/ledger-id` once for a new,
   empty ledger. Enter the same UUID and `/srv/daily-motion-ledger` in the
   protected runtime settings. Keep later starts pointed at the existing file.
3. Register a Linux service running as the dedicated user with the protected
   runtime environment, `WorkingDirectory` set to `services/api`, and a mount
   dependency for the ledger (`RequiresMountsFor=/srv/daily-motion-ledger` if
   using systemd). Run this command and check loopback readiness before routing
   phone traffic:

   ```sh
   .venv/bin/uvicorn daily_motion.main:app --host 127.0.0.1 --port 8000 --no-access-log
   curl --fail http://127.0.0.1:8000/readyz
   ```

4. Join the host and rehearsal phones to the personal tailnet. Restrict the
   showcase host's HTTPS port to the rehearsal users in the tailnet policy and
   verify a device outside it cannot connect. On this dedicated host run
   `sudo tailscale serve --bg 8000`, complete the HTTPS prompt, and use the
   origin from `tailscale serve status` as `DM_API_URL`. Leave Funnel disabled.
   Verify the private HTTPS route and then run the admission probes below.
5. Create a protected backup off the database service and record retention and
   custody. On Supabase Free, use the supported logical export procedure with
   its documented coverage for application tables and provider-managed Auth.
   Keep the ledger separately and restore the database only into a disposable,
   fenced target. Require the pre-erasure restore control below before treating
   the setup as qualified. [Supabase backup guidance](https://supabase.com/docs/guides/platform/backups)

## Prepare the isolated services

1. Confirm the dedicated Supabase project and HTTPS service belong to the approved
   showcase environment. Use the [staging operator procedure](../staging/README.md#provisioning-order)
   for custom SMTP, six-digit OTP templates, TLS and runtime role provisioning.
   Use the dedicated project reference in the operator command and verify the
   running code's Alembic target is `0012`. `DM_ENVIRONMENT=staging` is used only
   by the operator process. The [checked-in Render blueprint](../../render.yaml)
   provisions the staging service.
2. Disable provider self-registration and pre-create the invited subjects. Set
   `DM_ENVIRONMENT=showcase` and `DM_SHOWCASE_OWNER_IDS` on the showcase API.
   Prepare two disposable invited subjects and one verified subject outside the
   API allowlist for the denial control. Verify actual delivery to the approved
   recipient inboxes. Record outcomes without addresses, codes or tokens.
3. Inject the restricted PostgreSQL URL, root certificate and independent cursor
   signing key through protected service configuration. Keep database admin and
   SMTP credentials in their operator and provider stores. Run the provisioner's
   `--verify-only` against the confirmed project to check revision, grants,
   required RLS and rollback-only owner isolation. Supply only HTTPS origins and
   the publishable key to mobile, using the [client template](mobile.example.json).
4. Mount a private, durable POSIX directory on the single writable API instance.
   Provision its `ledger-id` and set the matching directory and UUID in the API.
   Confirm ownership and write access with the restricted service account, and
   confirm the same mount and identity after a restart. Account erasure requires
   this independent store. Render persistent disks require an eligible paid
   service. Confirm plan and custody approval before provisioning.
   [Ledger setup](../../docs/PRIVACY.md#independent-erasure-checkpoints)
   · [Render persistent disks](https://render.com/docs/disks)

   The readiness probe checks directory write and search permissions without
   writing to the ledger. A successful probe does not measure disk capacity,
   verify fsync on the deployed filesystem or establish backup independence.
   Exercise checkpoint publication and the isolated restore during rehearsal.

## Probe and rehearse before opening the showcase

| Check | Evidence to record |
| --- | --- |
| Live candidate | Deployed revision matches the candidate, HTTPS certificate validates, `/healthz` and `/readyz` return 200, and unauthenticated `/v7/me` and `/v8/me` return 401. Record HTTP status and documented error code only. |
| Invited admission | An invited account receives and verifies an OTP, initializes and reads `/v8/me`. A verified subject outside the allowlist receives 403 `showcase_access_denied`. Check that an unregistered controlled address does not create a provider user. Supabase signup stays disabled and the app requests existing-user OTP. [Supabase email OTP](https://supabase.com/docs/guides/auth/auth-email-passwordless) |
| Older reader | Before accepting a qualifying mutation, open a disposable owner with the contract 7 control build. Accept a measured routine on the contract 8 build and verify the older reader now sees `upgrade_required`, with local pending work retained. Verify the current build still pulls and restores this owner's completed workout. |
| Routine deletion | With migration `0012` applied, use `DM_ROUTINE_DELETION=true` in an ignored contract 9 profile configuration. Verify unauthenticated `/v9/me` returns 401. Complete the [two-device deletion rehearsal](../../docs/SHOWCASE_DEVICE_CHECKLIST.md#qualify-standalone-routine-deletion) and keep an unaffected contract 8 control. |
| Backup and recovery | Record the actual backup schedule/retention, tested restore target, custody and measured recovery time. Restore a pre-erasure backup into a fenced disposable target. Preserve the independent ledger and verify the restored owner stays fenced and the erased workout is unavailable. Run the isolated restore procedure and record the unaffected owner/control case as well. Keep the restored target isolated until approved reconciliation. [Recovery runbook](../RECOVERY.md) · [Supabase backups](https://supabase.com/docs/guides/platform/backups) |
| Device and privacy readiness | Complete the [physical-device checklist](../../docs/SHOWCASE_DEVICE_CHECKLIST.md) with the signed candidate binaries, then record a go/no-go decision and unresolved cases. |

Use a disposable invited owner and an unrelated control for the restore drill.
Create the pre-erasure backup after both have accepted workouts. Permanently
erase the disposable workout and verify the peer and the independent ledger have
observed that commit. Preserve the latest ledger and restore the older database
into the isolated target. Start the candidate only within the recovery fence and
check both owners against that restored database. Record the outcome before any
operator reconciliation. Preserve the live database and ledger throughout.

For each OTP rehearsal, record whether the code arrived in the intended inbox,
invalid and expired codes failed, the invited subject could initialize, and the
outside-allowlist subject received 403. Record the SMTP mode and rate limits and
confirm provider self-registration remains disabled. Request issuance alone is
insufficient evidence of delivery.

If deployment needs to pause, close access at the dedicated service. Keep the
service image and client binaries for the highest reader floor in use, and
preserve the database, ledger and recovery fence for investigation.
