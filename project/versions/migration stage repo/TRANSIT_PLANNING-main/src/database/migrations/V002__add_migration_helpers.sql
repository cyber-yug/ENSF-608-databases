-- Version: 2   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Make the migration log fill itself in. Adds one column to meta.schema_history
--          (affected_objects) and the helper functions that every later migration calls.
-- Objects: meta.schema_history (new column affected_objects), meta.migration_in_progress,
--          meta.check_migration_finished(), meta.migration_in_force(),
--          meta.start_migration(), meta.finish_migration(), meta.v_migration_history
-- Undo   : U002__add_migration_helpers.sql
-- Note   : Nothing in schema public is touched. The 34 application tables stay as they are.
--          Existing log rows are not changed: the new column is simply empty (NULL) for them.
BEGIN;

-- 1. One migration at a time.
--    An advisory lock is a lock on a number instead of on a table. Every migration takes
--    the same number (608001), so a second person who runs a migration at the same moment
--    waits here until the first one has committed or rolled back. The lock is released
--    automatically at COMMIT or ROLLBACK.
SELECT pg_advisory_xact_lock(608001);

-- 2. Stop with a clear message if this version is already in the database
DO $$
BEGIN
    IF to_regclass('meta.schema_history') IS NULL THEN
        RAISE EXCEPTION 'meta.schema_history is missing: apply the baseline (version 1) first.';
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.columns
               WHERE table_schema = 'meta' AND table_name = 'schema_history'
                 AND column_name = 'affected_objects') THEN
        RAISE EXCEPTION 'Version 2 is already applied: meta.schema_history.affected_objects exists.';
    END IF;
END $$;

-- 3. WHERE: a place to record which objects a migration touched.
--    The column allows NULL and has no default, so the rows that are already in the log
--    keep exactly what they had.
ALTER TABLE meta.schema_history ADD COLUMN affected_objects varchar(500) NULL;
COMMENT ON COLUMN meta.schema_history.affected_objects IS
    'Objects the migration created or changed, as schema.name separated by commas. NULL for rows written before version 2.';

-- 4. Is a version in force?
--    A row of type BASELINE or SQL applies a version; a row of type UNDO takes it back.
--    The version is in force when it was applied more often than it was undone.
CREATE FUNCTION meta.migration_in_force(p_version int) RETURNS boolean
LANGUAGE sql STABLE AS $$
    SELECT count(*) FILTER (WHERE type IN ('BASELINE', 'SQL')) > count(*) FILTER (WHERE type = 'UNDO')
    FROM meta.schema_history
    WHERE version = p_version AND success;
$$;

-- 4b. No change without its log row.
--    start_migration puts one marker row into this small table and finish_migration takes
--    it out again. The trigger below runs at COMMIT. If the marker is still there, the
--    migration was started but never finished (for example because only a part of the
--    file was selected and run), so the trigger raises an error. An error at COMMIT undoes
--    the whole transaction, including the change. Between migrations the table is empty.
--    This is not auditing: it only watches the helper's own marker table.
CREATE TABLE meta.migration_in_progress (
    version     int          NOT NULL,
    type        varchar(10)  NOT NULL,
    script      varchar(200) NOT NULL,
    started_by  varchar(128) NOT NULL DEFAULT session_user,
    CONSTRAINT pk_migration_in_progress PRIMARY KEY (version)
);
COMMENT ON TABLE meta.migration_in_progress IS
    'Marker for a migration that is running in the current transaction. Always empty between migrations. Not part of the ITPMS data model.';

CREATE FUNCTION meta.check_migration_finished() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM meta.migration_in_progress WHERE version = NEW.version) THEN
        RAISE EXCEPTION 'Migration % (%) was started but not finished, so nothing was saved. Run the whole file, from BEGIN to COMMIT, with no text selected.',
                        NEW.version, NEW.script;
    END IF;
    RETURN NULL;
END $$;

-- DEFERRABLE INITIALLY DEFERRED means: do not check when the row is inserted, check at COMMIT.
CREATE CONSTRAINT TRIGGER trg_migration_must_finish
    AFTER INSERT ON meta.migration_in_progress
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION meta.check_migration_finished();

-- 5. start_migration: call it right after BEGIN, before the change.
--    It takes the lock and stops the file when
--      - the file name does not follow V###__name.sql (U###__name.sql for an undo),
--      - the number in the file name is not the version,
--      - the version is already applied (no double execution),
--      - an earlier version is missing (migrations run in order), or
--      - for an undo: the version is not applied, or a later version is still applied.
CREATE FUNCTION meta.start_migration(p_version int, p_script text, p_type text DEFAULT 'SQL')
RETURNS text
LANGUAGE plpgsql AS $$
DECLARE
    v_highest int;      -- highest version that is in force right now
    v_prefix  text;     -- V for a migration, U for an undo
    v_last    record;   -- the row that applied this version before, if any
BEGIN
    PERFORM pg_advisory_xact_lock(608001);

    IF p_type NOT IN ('SQL', 'UNDO') THEN
        RAISE EXCEPTION 'Type must be SQL or UNDO, not "%".', p_type;
    END IF;
    IF p_version IS NULL OR p_version < 2 OR p_version > 999 THEN
        RAISE EXCEPTION 'Version must be between 2 and 999 (version 1 is the baseline), not %.', p_version;
    END IF;

    v_prefix := CASE p_type WHEN 'SQL' THEN 'V' ELSE 'U' END;
    IF p_script IS NULL
       OR p_script !~ ('^' || v_prefix || lpad(p_version::text, 3, '0') || '__[a-z0-9]+(_[a-z0-9]+)*\.sql$') THEN
        RAISE EXCEPTION 'File name "%" does not fit version %: it must look like %__short_name.sql (small letters, digits, underscores).',
                        p_script, p_version, v_prefix || lpad(p_version::text, 3, '0');
    END IF;

    SELECT max(version) INTO v_highest
    FROM (SELECT DISTINCT version FROM meta.schema_history) AS v
    WHERE meta.migration_in_force(version);

    IF p_type = 'SQL' THEN
        IF meta.migration_in_force(p_version) THEN
            SELECT installed_by, installed_on, script INTO v_last
            FROM meta.schema_history
            WHERE version = p_version AND type = 'SQL' AND success
            ORDER BY installed_rank DESC LIMIT 1;
            RAISE EXCEPTION 'Version % is already applied (file %, by % on %). Nothing was changed.',
                            p_version, v_last.script, v_last.installed_by, v_last.installed_on;
        END IF;
        IF p_version <> coalesce(v_highest, 0) + 1 THEN
            RAISE EXCEPTION 'Version % cannot be applied now. This database is at version %, so the next one is %.',
                            p_version, coalesce(v_highest, 0), coalesce(v_highest, 0) + 1;
        END IF;
    ELSE
        IF NOT meta.migration_in_force(p_version) THEN
            RAISE EXCEPTION 'Version % is not applied in this database, so there is nothing to undo.', p_version;
        END IF;
        IF p_version <> v_highest THEN
            RAISE EXCEPTION 'Undo in reverse order: version % is still applied and must be undone before version %.',
                            v_highest, p_version;
        END IF;
    END IF;

    -- Leave the marker. finish_migration removes it; COMMIT is refused while it is there.
    IF EXISTS (SELECT 1 FROM meta.migration_in_progress WHERE version = p_version) THEN
        RAISE EXCEPTION 'Version % was already started in this transaction.', p_version;
    END IF;
    INSERT INTO meta.migration_in_progress (version, type, script) VALUES (p_version, p_type, p_script);

    RETURN format('Started %s of version %s (%s) as %s', lower(p_type), p_version, p_script, session_user);
END $$;

-- 6. finish_migration: call it after the change, right before COMMIT.
--    It writes the log row. The person running the file types nothing extra:
--      WHO   = session_user, the login that is connected (not typed by hand)
--      WHEN  = filled by the column default, the database clock
--      WHAT  = the description
--      WHERE = the affected objects
--    Because it runs in the same transaction as the change, either both are saved at
--    COMMIT or neither is.
CREATE FUNCTION meta.finish_migration(p_version int, p_script text, p_description text,
                                      p_affected_objects text,
                                      p_notes text DEFAULT NULL, p_type text DEFAULT 'SQL')
RETURNS text
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(608001);

    -- Take the marker out. If it is not there, start_migration did not run in this
    -- transaction with the same version, type and file name.
    DELETE FROM meta.migration_in_progress
    WHERE version = p_version AND type = p_type AND script = p_script;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'start_migration(%, ''%'') was not called in this transaction. Run the whole file, from BEGIN to COMMIT, with no text selected.',
                        p_version, p_script;
    END IF;
    IF p_description IS NULL OR btrim(p_description) = '' OR length(p_description) > 200 THEN
        RAISE EXCEPTION 'Description is required and can be at most 200 characters.';
    END IF;
    IF p_affected_objects IS NULL OR btrim(p_affected_objects) = '' OR length(p_affected_objects) > 500 THEN
        RAISE EXCEPTION 'Affected objects are required (for example public.trip) and can be at most 500 characters.';
    END IF;

    INSERT INTO meta.schema_history (version, description, type, script, notes, affected_objects,
                                     installed_by, execution_time_ms, success)
    VALUES (p_version, btrim(p_description), p_type, p_script, p_notes, btrim(p_affected_objects),
            session_user,
            (extract(epoch FROM clock_timestamp() - transaction_timestamp()) * 1000)::int,
            true);

    RETURN format('Recorded %s of version %s (%s) by %s', lower(p_type), p_version, p_script, session_user);
END $$;

-- 7. A view for reading the log with friendlier column names
CREATE VIEW meta.v_migration_history AS
SELECT h.installed_rank,
       'V' || lpad(h.version::text, 3, '0')   AS version_label,
       h.version,
       h.type,
       h.script                               AS filename,
       h.description,
       h.affected_objects,
       h.installed_by                         AS executed_by,
       h.installed_on                         AS executed_at,
       h.execution_time_ms,
       h.notes,
       meta.migration_in_force(h.version)     AS version_in_force
FROM meta.schema_history h;

-- 8. Record this migration with the helpers it has just created
SELECT meta.start_migration(2, 'V002__add_migration_helpers.sql');
SELECT meta.finish_migration(2, 'V002__add_migration_helpers.sql',
       'Added automatic migration history: column affected_objects, helper functions, marker table, view v_migration_history',
       'meta.schema_history, meta.migration_in_progress, meta.check_migration_finished, meta.migration_in_force, meta.start_migration, meta.finish_migration, meta.v_migration_history');

COMMIT;

-- 9. Read-only: the newest rows of the log, so you can see your own row
SELECT version_label, type, executed_by, executed_at, description, filename
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
