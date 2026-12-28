"""Reserve the contract-six compatibility floor for typed measurements."""

from alembic import op

revision = "0008"
down_revision = "0007"


def upgrade() -> None:
    op.execute("""
      ALTER TABLE training.owner_state
        DROP CONSTRAINT owner_state_minimum_sync_contract_check,
        ADD CONSTRAINT owner_state_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (1, 3, 5, 6));
      ALTER TABLE training.snapshots
        DROP CONSTRAINT snapshots_sync_contract_check,
        ADD CONSTRAINT snapshots_sync_contract_check CHECK (sync_contract IN (1, 3, 5, 6));

      ALTER POLICY routine_capable_server ON training.owner_state
        USING (minimum_sync_contract = 1 OR
          (minimum_sync_contract = 3 AND current_setting('app.server_sync_contract', true) = '3') OR
          (minimum_sync_contract IN (3, 5)
            AND current_setting('app.server_sync_contract', true) = '5') OR
          current_setting('app.server_sync_contract', true) = '6')
        WITH CHECK (minimum_sync_contract = 1 OR
          (minimum_sync_contract = 3 AND current_setting('app.server_sync_contract', true) = '3') OR
          (minimum_sync_contract IN (3, 5)
            AND current_setting('app.server_sync_contract', true) = '5') OR
          current_setting('app.server_sync_contract', true) = '6');

      ALTER TABLE training.workout_editing_owners
        ADD COLUMN minimum_sync_contract integer NOT NULL DEFAULT 5
          CHECK (minimum_sync_contract IN (5, 6));

      ALTER POLICY capable_owner_insert ON training.workout_editing_owners
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid AND (
          current_setting('app.server_sync_contract', true) = '6' OR
          (minimum_sync_contract = 5 AND current_setting('app.server_sync_contract', true) = '5')
        ));
      CREATE POLICY capable_owner_update ON training.workout_editing_owners FOR UPDATE
        USING (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND current_setting('app.server_sync_contract', true) = '6')
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND minimum_sync_contract = 6
          AND current_setting('app.server_sync_contract', true) = '6');

      CREATE OR REPLACE FUNCTION training.remember_workout_editing_owner() RETURNS trigger
        LANGUAGE plpgsql SET search_path=pg_catalog AS $$
        BEGIN
          IF NEW.minimum_sync_contract = 6 THEN
            INSERT INTO training.workout_editing_owners(owner_id, minimum_sync_contract)
              VALUES (NEW.owner_id, 6)
              ON CONFLICT (owner_id) DO UPDATE SET minimum_sync_contract = 6;
          ELSE
            INSERT INTO training.workout_editing_owners(owner_id)
              VALUES (NEW.owner_id) ON CONFLICT DO NOTHING;
          END IF;
          RETURN NEW;
        END;
        $$;
      DROP TRIGGER remember_workout_editing_owner ON training.owner_state;
      CREATE TRIGGER remember_workout_editing_owner
        AFTER INSERT OR UPDATE OF minimum_sync_contract ON training.owner_state
        FOR EACH ROW WHEN (NEW.minimum_sync_contract IN (5, 6))
        EXECUTE FUNCTION training.remember_workout_editing_owner();

      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (
          current_setting('app.server_sync_contract', true) = '6'
          OR (
            current_setting('app.server_sync_contract', true) = '5'
            AND NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id AND w.minimum_sync_contract = 6)
          )
          OR (
            NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id)
            AND (current_setting('app.server_sync_contract', true) IN ('3', '5')
              OR NOT EXISTS (SELECT 1 FROM training.routines r
                WHERE r.owner_id = account_retirements.owner_id))
          )
        );
    """)


def downgrade() -> None:
    raise RuntimeError("Measured workout data requires a forward fix; downgrade denied")
