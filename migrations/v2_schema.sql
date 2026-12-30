-- Migration Script: Upgrade Database Schema to Version 2
-- -------------------------------------------------------
-- Description:
--   This script upgrades the database schema from version 1 to version 2.
--   It adds new tables, modifies existing tables, and updates indexes as needed.
--
-- Execution Instructions (Staging Environment):
--   1. Ensure you have a backup of the staging database before running the migration.
--   2. Connect to the staging database using your preferred client, e.g.:
--        psql -h staging-db.example.com -U your_user -d your_database
--   3. Run the script within a transaction to allow rollback on failure:
--        \i path/to/your/migration_v2.sql
--   4. Verify the migration completed successfully:
--        SELECT version FROM schema_migrations ORDER BY applied_at DESC LIMIT 1;
--   5. If any step fails, rollback the transaction and investigate the error.
--
-- Note:
--   Adjust the schema name, table names, and column definitions as required for your
--   specific application schema.

BEGIN;

-- Record the migration version
INSERT INTO schema_migrations (version, applied_at)
VALUES (2, NOW())
ON CONFLICT (version) DO NOTHING;

-- Example change 1: Add a new column to an existing table
ALTER TABLE users
ADD COLUMN last_login TIMESTAMP WITH TIME ZONE NULL;

-- Example change 2: Create a new table for audit logs
CREATE TABLE audit_logs (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    action VARCHAR(255) NOT NULL,
    performed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    details JSONB
);

-- Example change 3: Add an index to improve query performance
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);

COMMIT;