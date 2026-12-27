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

      -- Keep the compatibility boundary visible to the owner's retirement
      -- policy even when a legacy binary cannot see the owner guard row.
      CREATE TABLE training.workout_editing_owners (
        owner_id uuid PRIMARY KEY REFERENCES training.owner_state(owner_id) ON DELETE CASCADE
      );
      REVOKE ALL ON training.workout_editing_owners FROM PUBLIC;
      ALTER TABLE training.workout_editing_owners ENABLE ROW LEVEL SECURITY;
      ALTER TABLE training.workout_editing_owners FORCE ROW LEVEL SECURITY;
      CREATE POLICY owner_read ON training.workout_editing_owners FOR SELECT
        USING (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid);
      CREATE POLICY capable_owner_insert ON training.workout_editing_owners FOR INSERT
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND current_setting('app.server_sync_contract', true) = '5');

      CREATE FUNCTION training.remember_workout_editing_owner() RETURNS trigger
        LANGUAGE plpgsql SET search_path=pg_catalog AS $$
        BEGIN
          INSERT INTO training.workout_editing_owners(owner_id)
            VALUES (NEW.owner_id) ON CONFLICT DO NOTHING;
          RETURN NEW;
        END;
        $$;
      REVOKE ALL ON FUNCTION training.remember_workout_editing_owner() FROM PUBLIC;
      CREATE TRIGGER remember_workout_editing_owner
        AFTER INSERT OR UPDATE OF minimum_sync_contract ON training.owner_state
        FOR EACH ROW WHEN (NEW.minimum_sync_contract = 5)
        EXECUTE FUNCTION training.remember_workout_editing_owner();

      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (
          current_setting('app.server_sync_contract', true) = '5'
          OR (
            NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id)
            AND (current_setting('app.server_sync_contract', true) = '3'
              OR NOT EXISTS (SELECT 1 FROM training.routines r
                WHERE r.owner_id = account_retirements.owner_id))
          )
        );
    """)


def downgrade() -> None:
    raise RuntimeError("Workout editing data requires a forward fix; downgrade denied")
