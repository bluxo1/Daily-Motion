"""Owner-scoped private notes with independent workout-note revisions."""

from alembic import op

revision = "0009"
down_revision = "0008"


def upgrade() -> None:
    op.execute("""
      CREATE TABLE training.workout_notes (
        owner_id uuid NOT NULL,
        session_id uuid NOT NULL,
        revision bigint NOT NULL CHECK (revision > 0),
        body text CHECK (body IS NULL OR char_length(body) BETWEEN 1 AND 1000),
        last_mutation_id uuid NOT NULL,
        last_digest text NOT NULL,
        PRIMARY KEY (owner_id, session_id),
        FOREIGN KEY (owner_id, session_id)
          REFERENCES training.workouts(owner_id, id) ON DELETE CASCADE
      );
      ALTER TABLE training.workout_notes ENABLE ROW LEVEL SECURITY;
      ALTER TABLE training.workout_notes FORCE ROW LEVEL SECURITY;
      CREATE POLICY owner_access ON training.workout_notes
        USING (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid)
        WITH CHECK (owner_id = nullif(current_setting('app.owner_id', true), '')::uuid);
      REVOKE ALL ON training.workout_notes FROM PUBLIC;
    """)


def downgrade() -> None:
    raise RuntimeError("Private workout notes require a forward fix")
