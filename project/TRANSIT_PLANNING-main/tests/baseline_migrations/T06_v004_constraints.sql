-- Test T06: version 4 names and NOT NULL rules                 Date: 2026-11-24
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Prove that V004__correct_names_and_nullability.sql did what it says:
--            - the tables community_route_stop and proposal_route_stop are now called
--              community_stop and proposal_stop, with renamed keys
--            - community.area is now community.area_m2, and its CHECK still works
--            - the 10 columns from the review no longer accept NULL
-- Needs  : schema version 4 (baseline + V002 + V003 + V004).
-- Safe   : Everything happens between BEGIN and ROLLBACK, so no row is kept. Test rows use
--          ids from 900001 and names starting with "T06". Run it on a local or test
--          database with EMPTY tables.
-- Result : read the MESSAGES tab (not Data Output). One line per test:
--            PASS  ...   the database behaved as expected
--            FAIL  ...   it did not
--          and a last line "T06 RESULT: n passed, 0 failed".
BEGIN;

DO $$
BEGIN
    IF to_regprocedure('meta.migration_in_force(int)') IS NULL THEN
        RAISE EXCEPTION 'Version 2 is not applied here: run V002, V003 and V004 first.';
    END IF;
END $$;

-- 0. Helpers (same as in T02). They live in pg_temp and disappear with the session.
CREATE TEMP TABLE t06_score (passed int NOT NULL, failed int NOT NULL) ON COMMIT DROP;
INSERT INTO t06_score VALUES (0, 0);

-- Runs a statement that MUST fail with the given error code.
--   23502 = NOT NULL      23514 = CHECK
CREATE FUNCTION pg_temp.must_fail(label text, wanted_code text, stmt text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE stmt;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = wanted_code THEN
            UPDATE t06_score SET passed = passed + 1;
            RAISE NOTICE 'PASS  % (rejected with %)', label, SQLSTATE;
        ELSE
            UPDATE t06_score SET failed = failed + 1;
            RAISE NOTICE 'FAIL  % (wanted %, got %: %)', label, wanted_code, SQLSTATE, SQLERRM;
        END IF;
        RETURN;
    END;
    UPDATE t06_score SET failed = failed + 1;
    RAISE NOTICE 'FAIL  % (the invalid statement was accepted)', label;
END $$;

-- Runs a query that returns one value and compares it with the expected text.
CREATE FUNCTION pg_temp.must_equal(label text, wanted text, query text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
    got text;
BEGIN
    EXECUTE query INTO got;
    IF got IS NOT DISTINCT FROM wanted THEN
        UPDATE t06_score SET passed = passed + 1;
        RAISE NOTICE 'PASS  % (= %)', label, got;
    ELSE
        UPDATE t06_score SET failed = failed + 1;
        RAISE NOTICE 'FAIL  % (wanted %, got %)', label, wanted, got;
    END IF;
END $$;

-- 1. Version 4 is recorded and in force
SELECT pg_temp.must_equal('H01 version 4 is in force in meta.schema_history', 'true',
    $q$ SELECT meta.migration_in_force(4) $q$);
SELECT pg_temp.must_equal('H02 the newest version 4 row is V004__correct_names_and_nullability.sql', 'SQL|V004__correct_names_and_nullability.sql', $q$
    SELECT type || '|' || script FROM meta.schema_history
    WHERE version = 4 AND success ORDER BY installed_rank DESC LIMIT 1 $q$);

-- 2. Names after V004
SELECT pg_temp.must_equal('S01 old tables are gone (community_route_stop, proposal_route_stop)', 'true/true', $q$
    SELECT (to_regclass('public.community_route_stop') IS NULL) || '/' ||
           (to_regclass('public.proposal_route_stop') IS NULL) $q$);
SELECT pg_temp.must_equal('S02 new tables exist (community_stop, proposal_stop)', 'true/true', $q$
    SELECT (to_regclass('public.community_stop') IS NOT NULL) || '/' ||
           (to_regclass('public.proposal_stop') IS NOT NULL) $q$);
SELECT pg_temp.must_equal('S03 community has area_m2 and no column area', 'area_m2', $q$
    SELECT string_agg(column_name, ',') FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'community' AND column_name IN ('area', 'area_m2') $q$);
SELECT pg_temp.must_equal('S04 the 7 renamed keys and checks exist', '7', $q$
    SELECT count(*) FROM pg_constraint
    WHERE conname IN ('pk_community_stop', 'fk_community_stop_community', 'fk_community_stop_stop',
                      'pk_proposal_stop', 'fk_proposal_stop_planning_proposal', 'fk_proposal_stop_stop',
                      'ck_community_area_m2') $q$);
-- Note: PostgreSQL 18 also gives every NOT NULL its own constraint name, for example
-- community_route_stop_stop_id_not_null. V004 does not rename those 4 names (a rename of
-- the table keeps them). They work the same, so S05 only looks at keys and checks.
SELECT pg_temp.must_equal('S05 no primary key, foreign key or check keeps an old name', '0', $q$
    SELECT count(*) FROM pg_constraint
    WHERE contype IN ('p', 'f', 'c', 'u')
      AND (conname LIKE '%community_route_stop%' OR conname LIKE '%proposal_route_stop%'
           OR conname = 'ck_community_area') $q$);
SELECT pg_temp.must_equal('S06 the 10 reviewed columns are NOT NULL', '10', $q$
    SELECT count(*) FROM information_schema.columns
    WHERE table_schema = 'public' AND is_nullable = 'NO'
      AND (table_name, column_name) IN (
          ('evaluation', 'accessibility_score'), ('evaluation', 'estimated_cost'),
          ('evaluation', 'evaluation_result'),   ('provider', 'contact_email'),
          ('provider', 'street'),                ('provider', 'postal_code'),
          ('vehicle', 'model_year'),             ('vehicle', 'fuel_type'),
          ('rider', 'display_name'),             ('stop', 'stop_type')) $q$);

-- 3. Valid rows that fill every V004 column
INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
OVERRIDING SYSTEM VALUE VALUES
    (900001, 'T06', 'Planner', 't06.planner@example.com', '2026-09-01 09:00', 'x'),
    (900004, 'T06', 'Rider',   't06.rider@example.com',   '2026-09-01 09:00', 'x');
INSERT INTO employee (user_id, employee_number) VALUES (900001, 'T06-E1');
INSERT INTO planner (user_id, planning_department) VALUES (900001, 'T06 Planning');
INSERT INTO rider (user_id, display_name) VALUES (900004, 'T06 rider');
INSERT INTO community (community_id, community_name, area_m2, latitude, longitude)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T06 Community', 2500000.00, 51.0447000, -114.0719000);
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE VALUES (900001, 'Local Bus', 'Low');
INSERT INTO postal_area (postal_code, city, province) VALUES ('T9T 9T9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, street, postal_code)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T06 Transit', 't06@example.com', '1 Test St', 'T9T 9T9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T06-S1', 'T06 Stop', 'Bus Stop', 51.0450000, -114.0700000);
INSERT INTO community_stop (community_id, stop_id) VALUES (900001, 900001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type,
                     seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T06-F1', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 900001, 900001);
INSERT INTO planning_proposal (proposal_id, title, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T06 upgrade stop', 'Stop Upgrade', '2026-10-05', 'Submitted', 900001);
INSERT INTO proposal_stop (proposal_id, stop_id) VALUES (900001, 900001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE VALUES (900001, '2026-10-10', 72.50, 150000.00, 'Recommended', 900001, 900001);

SELECT pg_temp.must_equal('V01 valid rows were accepted in the renamed tables', '1/1', $q$
    SELECT (SELECT count(*) FROM community_stop WHERE community_id = 900001) || '/' ||
           (SELECT count(*) FROM proposal_stop WHERE proposal_id = 900001) $q$);

-- 4. NULL is rejected in each of the 10 columns
SELECT pg_temp.must_fail('N01 NOT NULL: evaluation.accessibility_score', '23502',
    $q$ UPDATE evaluation SET accessibility_score = NULL WHERE evaluation_id = 900001 $q$);
SELECT pg_temp.must_fail('N02 NOT NULL: evaluation.estimated_cost', '23502',
    $q$ UPDATE evaluation SET estimated_cost = NULL WHERE evaluation_id = 900001 $q$);
SELECT pg_temp.must_fail('N03 NOT NULL: evaluation.evaluation_result', '23502',
    $q$ UPDATE evaluation SET evaluation_result = NULL WHERE evaluation_id = 900001 $q$);
SELECT pg_temp.must_fail('N04 NOT NULL: provider.contact_email', '23502',
    $q$ UPDATE provider SET contact_email = NULL WHERE provider_id = 900001 $q$);
SELECT pg_temp.must_fail('N05 NOT NULL: provider.street', '23502',
    $q$ UPDATE provider SET street = NULL WHERE provider_id = 900001 $q$);
SELECT pg_temp.must_fail('N06 NOT NULL: provider.postal_code', '23502',
    $q$ UPDATE provider SET postal_code = NULL WHERE provider_id = 900001 $q$);
SELECT pg_temp.must_fail('N07 NOT NULL: vehicle.model_year', '23502',
    $q$ UPDATE vehicle SET model_year = NULL WHERE vehicle_id = 900001 $q$);
SELECT pg_temp.must_fail('N08 NOT NULL: vehicle.fuel_type', '23502',
    $q$ UPDATE vehicle SET fuel_type = NULL WHERE vehicle_id = 900001 $q$);
SELECT pg_temp.must_fail('N09 NOT NULL: rider.display_name', '23502',
    $q$ UPDATE rider SET display_name = NULL WHERE user_id = 900004 $q$);
SELECT pg_temp.must_fail('N10 NOT NULL: stop.stop_type', '23502',
    $q$ UPDATE stop SET stop_type = NULL WHERE stop_id = 900001 $q$);
SELECT pg_temp.must_fail('N11 NOT NULL: a new stop without stop_type is rejected', '23502', $q$
    INSERT INTO stop (stop_id, stop_code, stop_name, latitude, longitude)
    OVERRIDING SYSTEM VALUE VALUES (900002, 'T06-S2', 'T06 no type', 51.0, -114.0) $q$);
SELECT pg_temp.must_fail('N12 NOT NULL: a new provider without contact e-mail is rejected', '23502', $q$
    INSERT INTO provider (provider_id, provider_name, street, postal_code)
    OVERRIDING SYSTEM VALUE VALUES (900002, 'T06 No Mail', '2 Test St', 'T9T 9T9') $q$);

-- 5. The renamed CHECK on area_m2 still works
SELECT pg_temp.must_fail('C01 CHECK ck_community_area_m2: negative area is rejected', '23514',
    $q$ UPDATE community SET area_m2 = -1 WHERE community_id = 900001 $q$);

-- 6. Summary, then undo everything
DO $$
DECLARE
    s t06_score;
BEGIN
    SELECT * INTO s FROM t06_score;
    RAISE NOTICE 'T06 RESULT: % passed, % failed', s.passed, s.failed;
END $$;

ROLLBACK;
