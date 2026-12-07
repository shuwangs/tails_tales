BEGIN;
ALTER TABLE pet_diary.users ADD COLUMN IF NOT EXISTS password_hash TEXT;
-- The existing exact-case constraint remains; this also prevents case variants.
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_unique ON pet_diary.users (LOWER(email));
CREATE TABLE IF NOT EXISTS pet_diary.sessions (
 token_hash TEXT PRIMARY KEY,
 user_id INTEGER NOT NULL REFERENCES pet_diary.users(id) ON DELETE CASCADE,
 expires_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_expiry_idx ON pet_diary.sessions(expires_at);
COMMIT;
