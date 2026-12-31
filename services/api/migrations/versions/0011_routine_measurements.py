"""Fence measured templates and workout snapshots behind contract 8."""

from alembic import op

revision = "0011"
down_revision = "0010"


def upgrade() -> None:
    op.execute("""
      ALTER TABLE training.owner_state
        DROP CONSTRAINT owner_state_minimum_sync_contract_check,
        ADD CONSTRAINT owner_state_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (1, 3, 5, 6, 7, 8));
      ALTER TABLE training.snapshots
        DROP CONSTRAINT snapshots_sync_contract_check,
        ADD CONSTRAINT snapshots_sync_contract_check CHECK (sync_contract IN (1, 3, 5, 6, 7, 8));
      ALTER TABLE training.workout_editing_owners
        DROP CONSTRAINT workout_editing_owners_minimum_sync_contract_check,
        ADD CONSTRAINT workout_editing_owners_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (5, 6, 7, 8));

      DROP TRIGGER remember_workout_editing_owner ON training.owner_state;
      CREATE TRIGGER remember_workout_editing_owner
        AFTER INSERT OR UPDATE OF minimum_sync_contract ON training.owner_state
        FOR EACH ROW WHEN (NEW.minimum_sync_contract >= 5)
        EXECUTE FUNCTION training.remember_workout_editing_owner();

      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (
          current_setting('app.server_sync_contract', true) = '8'
          OR (
            current_setting('app.server_sync_contract', true) IN ('5', '6', '7')
            AND NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id AND w.minimum_sync_contract >
                nullif(current_setting('app.server_sync_contract', true), '')::integer)
          )
          OR (
            NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id)
            AND (current_setting('app.server_sync_contract', true) IN ('3', '5', '6', '7')
              OR NOT EXISTS (SELECT 1 FROM training.routines r
                WHERE r.owner_id = account_retirements.owner_id))
          )
        );
    """)


def downgrade() -> None:
    raise RuntimeError("Synchronized measured targets require a forward fix; downgrade denied")
