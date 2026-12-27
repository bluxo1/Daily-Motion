"""Reserve an owner and snapshot capability for active workout editing."""

from alembic import op

revision = "0007"
down_revision = "0006"


def upgrade() -> None:
    op.execute("""
      ALTER TABLE training.owner_state
        DROP CONSTRAINT owner_state_minimum_sync_contract_check,
        ADD CONSTRAINT owner_state_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (1, 3, 5));
      ALTER TABLE training.snapshots
        DROP CONSTRAINT snapshots_sync_contract_check,
        ADD CONSTRAINT snapshots_sync_contract_check CHECK (sync_contract IN (1, 3, 5));

      ALTER POLICY routine_capable_server ON training.owner_state
        USING (minimum_sync_contract = 1 OR
          (minimum_sync_contract = 3 AND current_setting('app.server_sync_contract', true) = '3') OR
          current_setting('app.server_sync_contract', true) = '5')
        WITH CHECK (minimum_sync_contract = 1 OR
          (minimum_sync_contract = 3 AND current_setting('app.server_sync_contract', true) = '3') OR
          current_setting('app.server_sync_contract', true) = '5');

      -- An older binary can mistake a hidden owner row for a missing owner.
      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (current_setting('app.server_sync_contract', true) = '5');
    """)


def downgrade() -> None:
    raise RuntimeError("Workout editing data requires a forward fix; downgrade denied")
