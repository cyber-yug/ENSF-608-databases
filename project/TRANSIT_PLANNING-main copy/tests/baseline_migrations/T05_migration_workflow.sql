-- Test T05: migration workflow                                 Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Prove that the helper functions of version 2 do their job: they record who,
--          when, what and where; they refuse a second execution, a wrong file name and a
--          skipped version; a failed migration leaves no row; undo goes in reverse order.
-- Needs  : version 2 (V002__add_migration_helpers.sql) applied in this database.
-- Safe   : Everything happens between BEGIN and ROLLBACK, so no change and no log row is
--          kept. Rows are looked up by the test's own file name, so it also works on a
--          database that has older rows for the same version. Run it on a local or test database. (The row counter of the log moves on
--          by a few numbers; that is harmless but is the reason not to run it on Neon.)
-- Result : read the MESSAGES tab. One line per test starting with PASS or FAIL, and a last
--          line "T05 RESULT: n passed, 0 failed".
BEGIN;

DO $$
BEGIN
    IF to_regprocedure('meta.start_migration(int, text, text)') IS NULL THEN
        RAISE EXCEPTION 'Version 2 is not applied here: run V002__add_migration_helpers.sql first.';
    END IF;
END $$;

-- 0. Helpers (same idea as in T02). They live in pg_temp and disappear with the session.
CREATE TEMP TABLE t05_score (passed int NOT NULL, failed int NOT NULL) ON COMMIT DROP;
INSERT INTO t05_score VALUES (0, 0);

-- Runs a statement that MUST fail with the given error code.
--   P0001 = stopped by RAISE EXCEPTION in a helper function    22012 = division by zero
CREATE FUNCTION pg_temp.must_fail(label text, wanted_code text, stmt text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE stmt;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = wanted_code THEN
            UPDATE t05_score SET passed = passed + 1;
            RAISE NOTICE 'PASS  % (refused: %)', label, SQLERRM;
        ELSE
            UPDATE t05_score SET failed = failed + 1;
            RAISE NOTICE 'FAIL  % (wanted %, got %: %)', label, wanted_code, SQLSTATE, SQLERRM;
        END IF;
        RETURN;
    END;
    UPDATE t05_score SET failed = failed + 1;
    RAISE NOTICE 'FAIL  % (the statement was accepted)', label;
END $$;

-- Runs a query that returns one value and compares it with the expected text.
CREATE FUNCTION pg_temp.must_equal(label text, wanted text, query text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
    got text;
BEGIN
    EXECUTE query INTO got;
    IF got IS NOT DISTINCT FROM wanted THEN
        UPDATE t05_score SET passed = passed + 1;
        RAISE NOTICE 'PASS  % (= %)', label, got;
    ELSE
        UPDATE t05_score SET failed = failed + 1;
        RAISE NOTICE 'FAIL  % (wanted %, got %)', label, wanted, got;
    END IF;
END $$;

-- 1. The tests. n is the next free version of THIS database, so the test adapts itself.
DO $$
DECLARE
    n     int;
    vfile text;
    ufile text;
BEGIN
    SELECT coalesce(max(version), 0) + 1 INTO n
    FROM (SELECT DISTINCT version FROM meta.schema_history) AS v
    WHERE meta.migration_in_force(version);
    vfile := 'V' || lpad(n::text, 3, '0') || '__t05_test.sql';
    ufile := 'U' || lpad(n::text, 3, '0') || '__t05_test.sql';
    RAISE NOTICE 'T05 uses version % (file %)', n, vfile;

    -- refusals before anything is applied
    PERFORM pg_temp.must_fail('W01 file name with ONE underscore is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L)', n, replace(vfile, '__', '_')));
    PERFORM pg_temp.must_fail('W02 file name with a different number is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L)', n, 'V' || lpad((n + 1)::text, 3, '0') || '__t05_test.sql'));
    PERFORM pg_temp.must_fail('W03 skipping a version is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L)', n + 1, 'V' || lpad((n + 1)::text, 3, '0') || '__t05_test.sql'));
    PERFORM pg_temp.must_fail('W04 finish without start is refused', 'P0001',
        format('SELECT meta.finish_migration(%s, %L, %L, %L)', n, vfile, 'T05 no start', 'public.v_t05_test'));
    PERFORM pg_temp.must_fail('W21 a migration that was started but not finished cannot be saved', 'P0001',
        format($f$ DO $x$ BEGIN
                       PERFORM meta.start_migration(%s, %L);
                       SET CONSTRAINTS ALL IMMEDIATE;   -- do now what COMMIT would do
                   END $x$ $f$, n, vfile));

    -- a migration that fails in the middle
    PERFORM pg_temp.must_fail('W05 a migration that fails in the middle is stopped', '22012',
        format($f$ DO $x$ BEGIN
                       PERFORM meta.start_migration(%s, %L);
                       CREATE VIEW public.v_t05_failed AS SELECT 1 AS x;
                       PERFORM 1 / 0;
                       PERFORM meta.finish_migration(%s, %L, 'T05 never recorded', 'public.v_t05_failed');
                   END $x$ $f$, n, vfile, n, vfile));
    PERFORM pg_temp.must_equal('W06 after the failure: no log row and no half-made object', '0/true',
        format($f$ SELECT count(*) || '/' || (to_regclass('public.v_t05_failed') IS NULL)
                   FROM meta.schema_history WHERE script = %L $f$, vfile));

    -- a migration that succeeds
    PERFORM meta.start_migration(n, vfile);
    CREATE VIEW public.v_t05_test AS SELECT 1 AS x;
    PERFORM meta.finish_migration(n, vfile, 'T05 created view v_t05_test', 'public.v_t05_test');

    PERFORM pg_temp.must_equal('W07 WHO: the row holds the login that ran it (session_user)', 'true',
        format('SELECT installed_by = session_user FROM meta.schema_history WHERE script = %L', vfile));
    PERFORM pg_temp.must_equal('W08 WHEN: the row holds the current database time', 'true',
        format($f$ SELECT installed_on BETWEEN localtimestamp - interval '5 minutes'
                                           AND localtimestamp + interval '1 minute'
                   FROM meta.schema_history WHERE script = %L $f$, vfile));
    PERFORM pg_temp.must_equal('W09 WHAT, WHERE and WHICH: version, type, file, description, objects',
        n || '|SQL|' || vfile || '|T05 created view v_t05_test|public.v_t05_test',
        format($f$ SELECT version || '|' || type || '|' || script || '|' || description || '|' || affected_objects
                   FROM meta.schema_history WHERE script = %L $f$, vfile));
    PERFORM pg_temp.must_equal('W10 the version is now in force', 'true',
        format('SELECT meta.migration_in_force(%s)', n));
    PERFORM pg_temp.must_equal('W11 the view v_migration_history shows it with a label', 'V' || lpad(n::text, 3, '0'),
        'SELECT version_label FROM meta.v_migration_history ORDER BY installed_rank DESC LIMIT 1');

    -- no double execution
    PERFORM pg_temp.must_fail('W12 running the same version again is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L)', n, vfile));
    PERFORM pg_temp.must_fail('W13 a second finish in the same transaction is refused', 'P0001',
        format('SELECT meta.finish_migration(%s, %L, %L, %L)', n, vfile, 'T05 twice', 'public.v_t05_test'));
    PERFORM pg_temp.must_equal('W14 exactly one log row for this file', '1',
        format('SELECT count(*) FROM meta.schema_history WHERE script = %L', vfile));

    -- undo
    PERFORM pg_temp.must_fail('W15 an undo with a V file name is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L, %L)', n, vfile, 'UNDO'));
    PERFORM pg_temp.must_fail('W16 the baseline (version 1) cannot be undone with a U file', 'P0001',
        'SELECT meta.start_migration(1, ''U001__t05_test.sql'', ''UNDO'')');
    PERFORM meta.start_migration(n, ufile, 'UNDO');
    DROP VIEW public.v_t05_test;
    PERFORM meta.finish_migration(n, ufile, 'Undo: T05 dropped view v_t05_test', 'public.v_t05_test', NULL, 'UNDO');
    PERFORM pg_temp.must_equal('W17 after the undo the version is no longer in force', 'false',
        format('SELECT meta.migration_in_force(%s)', n));
    PERFORM pg_temp.must_equal('W18 the undo is a second row of type UNDO with the U file', 'UNDO|' || ufile,
        format($f$ SELECT type || '|' || script FROM meta.schema_history
                   WHERE version = %s ORDER BY installed_rank DESC LIMIT 1 $f$, n));
    PERFORM pg_temp.must_fail('W19 undoing a version that is not applied is refused', 'P0001',
        format('SELECT meta.start_migration(%s, %L, %L)', n, ufile, 'UNDO'));

    -- apply again after an undo
    PERFORM meta.start_migration(n, vfile);
    CREATE VIEW public.v_t05_test AS SELECT 1 AS x;
    PERFORM meta.finish_migration(n, vfile, 'T05 created view v_t05_test again', 'public.v_t05_test');
    PERFORM pg_temp.must_equal('W20 a version can be applied again after its undo', 'true/3',
        format($f$ SELECT meta.migration_in_force(%s) || '/' || count(*)
                   FROM meta.schema_history WHERE script IN (%L, %L) $f$, n, vfile, ufile));
END $$;

-- 2. Summary, then undo everything
DO $$
DECLARE
    s t05_score;
BEGIN
    SELECT * INTO s FROM t05_score;
    RAISE NOTICE 'T05 RESULT: % passed, % failed', s.passed, s.failed;
END $$;

ROLLBACK;
