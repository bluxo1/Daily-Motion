"""Fence routine retirement behind contract 9."""

from alembic import op

revision = "0012"
down_revision = "0011"


def upgrade() -> None:
    op.execute("""
      ALTER TABLE training.retired_ids
        ADD COLUMN routine_root boolean NOT NULL DEFAULT false;
      ALTER TABLE training.owner_state
        DROP CONSTRAINT owner_state_minimum_sync_contract_check,
        ADD CONSTRAINT owner_state_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (1, 3, 5, 6, 7, 8, 9));
      ALTER TABLE training.snapshots
        DROP CONSTRAINT snapshots_sync_contract_check,
        ADD CONSTRAINT snapshots_sync_contract_check CHECK (sync_contract IN (1, 3, 5, 6, 7, 8, 9));
      ALTER TABLE training.workout_editing_owners
        DROP CONSTRAINT workout_editing_owners_minimum_sync_contract_check,
        ADD CONSTRAINT workout_editing_owners_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (5, 6, 7, 8, 9));

      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (
          current_setting('app.server_sync_contract', true) = '9'
          OR (
            current_setting('app.server_sync_contract', true) IN ('5', '6', '7', '8')
            AND NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id AND w.minimum_sync_contract >
                nullif(current_setting('app.server_sync_contract', true), '')::integer)
          )
          OR (
            NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id)
            AND (current_setting('app.server_sync_contract', true) IN ('3', '5', '6', '7', '8')
              OR NOT EXISTS (SELECT 1 FROM training.routines r
                WHERE r.owner_id = account_retirements.owner_id))
          )
        );
    """)


def downgrade() -> None:
    raise RuntimeError("Synchronized routine retirements require a forward fix; downgrade denied")
