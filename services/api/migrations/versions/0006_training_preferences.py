"""Owner-scoped, explicitly confirmed account training preferences."""

from alembic import op

revision = "0006"
down_revision = "0005"


def upgrade() -> None:
    op.execute("""
      CREATE TABLE training.training_preferences (
        owner_id uuid PRIMARY KEY REFERENCES training.profiles(owner_id) ON DELETE CASCADE,
        revision bigint NOT NULL CHECK (revision >= 0),
        setup text NOT NULL CHECK (setup IN ('required','skipped','complete')),
        unit text CHECK (unit IN ('kg','lb')),
        focus text CHECK (focus IN ('strength','hypertrophy')),
        effort_scale text CHECK (effort_scale IN ('rir','rpe')),
        last_mutation_id uuid,
        last_digest text,
        CHECK (
          (setup='required' AND revision=0 AND unit IS NULL AND focus IS NULL
            AND effort_scale IS NULL AND last_mutation_id IS NULL AND last_digest IS NULL)
          OR (setup IN ('skipped','complete') AND revision>0
            AND last_mutation_id IS NOT NULL AND last_digest IS NOT NULL
            AND ((setup='complete' AND unit IS NOT NULL AND focus IS NOT NULL)
              OR (setup='skipped' AND unit IS NULL AND focus IS NULL AND effort_scale IS NULL)))
        )
      );
      ALTER TABLE training.training_preferences ENABLE ROW LEVEL SECURITY;
      ALTER TABLE training.training_preferences FORCE ROW LEVEL SECURITY;
      CREATE POLICY owner_access ON training.training_preferences
        USING(owner_id=nullif(current_setting('app.owner_id',true),'')::uuid)
        WITH CHECK(owner_id=nullif(current_setting('app.owner_id',true),'')::uuid);
      REVOKE ALL ON training.training_preferences FROM PUBLIC;
    """)


def downgrade() -> None:
    raise RuntimeError("Preference history must be retained; use a forward fix")
