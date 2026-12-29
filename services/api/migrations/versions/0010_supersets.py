"""Add owner-scoped workout groups and the contract-seven reader floor."""

from alembic import op

revision = "0010"
down_revision = "0009"


def upgrade() -> None:
    op.execute("""
      ALTER TABLE training.workouts ADD COLUMN supersets jsonb;
      ALTER TABLE training.workouts ADD CONSTRAINT workouts_supersets_array
        CHECK (supersets IS NULL OR jsonb_typeof(supersets) = 'array');
      ALTER TABLE training.owner_state
        DROP CONSTRAINT owner_state_minimum_sync_contract_check,
        ADD CONSTRAINT owner_state_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (1, 3, 5, 6, 7));
      ALTER TABLE training.snapshots
        DROP CONSTRAINT snapshots_sync_contract_check,
        ADD CONSTRAINT snapshots_sync_contract_check CHECK (sync_contract IN (1, 3, 5, 6, 7));
      ALTER TABLE training.workout_editing_owners
        DROP CONSTRAINT workout_editing_owners_minimum_sync_contract_check,
        ADD CONSTRAINT workout_editing_owners_minimum_sync_contract_check
          CHECK (minimum_sync_contract IN (5, 6, 7));

      ALTER POLICY routine_capable_server ON training.owner_state
        USING (minimum_sync_contract <= coalesce(
          nullif(current_setting('app.server_sync_contract', true), '')::integer, 1))
        WITH CHECK (minimum_sync_contract <= coalesce(
          nullif(current_setting('app.server_sync_contract', true), '')::integer, 1));
      ALTER POLICY capable_owner_insert ON training.workout_editing_owners
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND minimum_sync_contract <= coalesce(
            nullif(current_setting('app.server_sync_contract', true), '')::integer, 1));
      ALTER POLICY capable_owner_update ON training.workout_editing_owners
        USING (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND minimum_sync_contract <= coalesce(
            nullif(current_setting('app.server_sync_contract', true), '')::integer, 1))
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid
          AND minimum_sync_contract >= 6 AND minimum_sync_contract <=
            nullif(current_setting('app.server_sync_contract', true), '')::integer);

      CREATE OR REPLACE FUNCTION training.remember_workout_editing_owner() RETURNS trigger
        LANGUAGE plpgsql SET search_path=pg_catalog AS $$
        BEGIN
          IF NEW.minimum_sync_contract >= 6 THEN
            INSERT INTO training.workout_editing_owners(owner_id, minimum_sync_contract)
              VALUES (NEW.owner_id, NEW.minimum_sync_contract)
              ON CONFLICT (owner_id) DO UPDATE
                SET minimum_sync_contract = excluded.minimum_sync_contract
                WHERE workout_editing_owners.minimum_sync_contract < excluded.minimum_sync_contract;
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
        FOR EACH ROW WHEN (NEW.minimum_sync_contract IN (5, 6, 7))
        EXECUTE FUNCTION training.remember_workout_editing_owner();

      ALTER POLICY routine_capable_retirement ON training.account_retirements
        WITH CHECK (
          current_setting('app.server_sync_contract', true) = '7'
          OR (
            current_setting('app.server_sync_contract', true) IN ('5', '6')
            AND NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id AND w.minimum_sync_contract >
                nullif(current_setting('app.server_sync_contract', true), '')::integer)
          )
          OR (
            NOT EXISTS (SELECT 1 FROM training.workout_editing_owners w
              WHERE w.owner_id = account_retirements.owner_id)
            AND (current_setting('app.server_sync_contract', true) IN ('3', '5', '6')
              OR NOT EXISTS (SELECT 1 FROM training.routines r
                WHERE r.owner_id = account_retirements.owner_id))
          )
        );
    """)


def downgrade() -> None:
    raise RuntimeError("Synchronized supersets require a forward fix; downgrade denied")
