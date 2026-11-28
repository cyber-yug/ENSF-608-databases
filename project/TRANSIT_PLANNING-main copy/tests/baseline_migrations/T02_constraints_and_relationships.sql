-- Test T02: constraints and relationships                      Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Updated: 2026-11-24 for version 4 (V004__correct_names_and_nullability.sql): new table
--          names community_stop and proposal_stop, column community.area_m2, and the
--          invalid rows N05, N08 and N22 now fill the columns V004 made NOT NULL, so that
--          each of them is still rejected for the reason in its label.
-- Needs  : schema version 4 (baseline + V002 + V003 + V004). The NOT NULL rules of V004
--          themselves are tested in T06_v004_constraints.sql.
-- Purpose: Prove that the 34 tables accept valid rows, reject invalid rows, and can be
--          joined along their relationships.
-- Safe   : Everything happens between BEGIN and ROLLBACK, so no row is kept. Test rows use
--          ids from 900001 and names starting with "T02" so they cannot be mistaken for
--          real data. Run it on a local or test database with EMPTY tables.
-- Result : read the MESSAGES tab (not Data Output). One line per test:
--            PASS  ...   the database behaved as expected
--            FAIL  ...   it did not
--          and a last line "T02 RESULT: n passed, 0 failed".
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.community_stop') IS NULL THEN
        RAISE EXCEPTION 'T02 is written for schema version 4: run V002, V003 and V004 first.';
    END IF;
END $$;

-- 0. Helpers. They live in pg_temp, so they disappear when the session ends.
CREATE TEMP TABLE t02_score (passed int NOT NULL, failed int NOT NULL) ON COMMIT DROP;
INSERT INTO t02_score VALUES (0, 0);

-- Runs a statement that MUST fail with the given error code.
--   23505 = duplicate key      23503 = foreign key      23502 = NOT NULL
--   23514 = CHECK              428C9 = cannot write a generated or identity column
CREATE FUNCTION pg_temp.must_fail(label text, wanted_code text, stmt text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE stmt;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = wanted_code THEN
            UPDATE t02_score SET passed = passed + 1;
            RAISE NOTICE 'PASS  % (rejected with %)', label, SQLSTATE;
        ELSE
            UPDATE t02_score SET failed = failed + 1;
            RAISE NOTICE 'FAIL  % (wanted %, got %: %)', label, wanted_code, SQLSTATE, SQLERRM;
        END IF;
        RETURN;
    END;
    UPDATE t02_score SET failed = failed + 1;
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
        UPDATE t02_score SET passed = passed + 1;
        RAISE NOTICE 'PASS  % (= %)', label, got;
    ELSE
        UPDATE t02_score SET failed = failed + 1;
        RAISE NOTICE 'FAIL  % (wanted %, got %)', label, wanted, got;
    END IF;
END $$;

-- 1. Valid rows: one small, connected example that touches all 34 tables.
--    Parents are inserted before children. OVERRIDING SYSTEM VALUE lets the test choose
--    the ids, so the id counters of the real tables are not used up.
INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
OVERRIDING SYSTEM VALUE VALUES
    (900001, 'T02', 'Planner',   't02.planner@example.com',   '2026-09-01 09:00', 'x'),
    (900002, 'T02', 'Inspector', 't02.inspector@example.com', '2026-09-01 09:00', 'x'),
    (900003, 'T02', 'Worker',    't02.worker@example.com',    '2026-09-01 09:00', 'x'),
    (900004, 'T02', 'Rider',     't02.rider@example.com',     '2026-09-01 09:00', 'x');
INSERT INTO employee (user_id, employee_number) VALUES
    (900001, 'T02-E1'), (900002, 'T02-E2'), (900003, 'T02-E3');
INSERT INTO rider (user_id, display_name) VALUES (900004, 'T02 rider');
INSERT INTO rider_accessibility_need (rider_id, accessibility_need) VALUES (900004, 'Wheelchair');
INSERT INTO planner (user_id, planning_department) VALUES (900001, 'T02 Planning');
INSERT INTO inspector (user_id, certification_number, certification_expiry) VALUES (900002, 'T02-CERT', '2027-12-31');
INSERT INTO maintenance_worker (user_id, job_title) VALUES (900003, 'T02 Technician');

INSERT INTO community (community_id, community_name, area_m2, latitude, longitude)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T02 Community', 2500000.00, 51.0447000, -114.0719000);
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count) VALUES
    (900001, '65+',   'Female', 'With Disability',    120),
    (900001, '25-44', 'Male',   'Without Disability', 800);

INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE VALUES (900001, 'Local Bus', 'Low');
INSERT INTO postal_area (postal_code, city, province) VALUES ('T9T 9T9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, street, postal_code)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T02 Transit', 't02@example.com', '1 Test St', 'T9T 9T9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T02-901', 'T02 Route', 'Active', 900001, 900001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE VALUES
    (900001, 'T02-S1', 'T02 First Stop',  'Bus Stop', 51.0450000, -114.0700000),
    (900002, 'T02-S2', 'T02 Second Stop', 'Bus Stop', 51.0500000, -114.0700000);
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id) VALUES (900001, 1, 900001), (900001, 2, 900002);
INSERT INTO community_stop (community_id, stop_id) VALUES (900001, 900001);

INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, route_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', 900001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type,
                     seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T02-F1', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 900001, 900001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival,
                  actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE VALUES
    (900001, '2026-10-01', 'Completed', '2026-10-01 08:00', '2026-10-01 08:40',
             '2026-10-01 08:02', '2026-10-01 08:47', 35, 900001, 900001);

INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE VALUES
    (900001, 'T02 Wheelchair Ramp', 'Accessibility', 'BOTH'),
    (900002, 'T02 Shelter',         'Comfort',       'STOP');
INSERT INTO vehicle_feature (vehicle_id, feature_type_id) VALUES (900001, 900001);
INSERT INTO stop_feature (stop_id, feature_type_id, feature_condition, last_updated)   -- quantity left out on purpose
VALUES (900001, 900002, 'Poor', '2026-10-01 09:00');

INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status,
                             rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE VALUES
    (900001, 'Delay',  '2026-10-01 09:00', 'T02 bus was late',       'Submitted', 900004, NULL,   900001, NULL),
    (900002, 'Damage', '2026-10-01 09:30', 'T02 shelter glass broke', 'Submitted', 900004, 900001, NULL,   NULL);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE VALUES (900001, '2026-10-02 10:00', 'Incident Response', 'Fair', 900002, 900001);
INSERT INTO inspection_incident (inspection_id, incident_id) VALUES (900001, 900002);
INSERT INTO inspection_note (inspection_id, note) VALUES (900001, 'T02 glass panel cracked');
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, stop_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE VALUES (900001, '2026-10-03 09:00', 'T02 replace shelter glass', 'High', 'Open', 900001, 900003);
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (900001, 1, 'T02 cracked shelter glass', 'High', 'Open', 900002, 900001);

INSERT INTO planning_proposal (proposal_id, title, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE VALUES (900001, 'T02 upgrade first stop', 'Stop Upgrade', '2026-10-05', 'Submitted', 900001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE VALUES (900001, '2026-10-10', 72.50, 150000.00, 'Recommended', 900001, 900001);
INSERT INTO evaluation_comment (evaluation_id, comment_text) VALUES (900001, 'T02 good value');
INSERT INTO proposal_community (proposal_id, community_id) VALUES (900001, 900001);
INSERT INTO proposal_route (proposal_id, route_id) VALUES (900001, 900001);
INSERT INTO proposal_stop (proposal_id, stop_id) VALUES (900001, 900001);

-- 2. Checks on the valid rows
SELECT pg_temp.must_equal('V01 all 34 tables accepted a valid row', '34', $q$
    SELECT count(*) FROM (
        SELECT 1 FROM app_user HAVING count(*) > 0 UNION ALL SELECT 1 FROM employee HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM rider HAVING count(*) > 0 UNION ALL SELECT 1 FROM rider_accessibility_need HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM planner HAVING count(*) > 0 UNION ALL SELECT 1 FROM inspector HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM maintenance_worker HAVING count(*) > 0 UNION ALL SELECT 1 FROM community HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM demographic HAVING count(*) > 0 UNION ALL SELECT 1 FROM transport_mode HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM postal_area HAVING count(*) > 0 UNION ALL SELECT 1 FROM provider HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM route HAVING count(*) > 0 UNION ALL SELECT 1 FROM stop HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM route_serves_stop HAVING count(*) > 0 UNION ALL SELECT 1 FROM community_stop HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM schedule HAVING count(*) > 0 UNION ALL SELECT 1 FROM vehicle HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM trip HAVING count(*) > 0 UNION ALL SELECT 1 FROM feature_type HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM vehicle_feature HAVING count(*) > 0 UNION ALL SELECT 1 FROM stop_feature HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM incident_report HAVING count(*) > 0 UNION ALL SELECT 1 FROM inspection HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM inspection_incident HAVING count(*) > 0 UNION ALL SELECT 1 FROM inspection_note HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM maintenance_order HAVING count(*) > 0 UNION ALL SELECT 1 FROM inspection_finding HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM planning_proposal HAVING count(*) > 0 UNION ALL SELECT 1 FROM evaluation HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM evaluation_comment HAVING count(*) > 0 UNION ALL SELECT 1 FROM proposal_community HAVING count(*) > 0 UNION ALL
        SELECT 1 FROM proposal_route HAVING count(*) > 0 UNION ALL SELECT 1 FROM proposal_stop HAVING count(*) > 0
    ) filled $q$);
SELECT pg_temp.must_equal('V02 DEFAULT fills stop_feature.quantity', '1',
    $q$ SELECT quantity FROM stop_feature WHERE stop_id = 900001 AND feature_type_id = 900002 $q$);
SELECT pg_temp.must_equal('V03 is_accessibility is derived from category (Accessibility)', 'true',
    $q$ SELECT is_accessibility FROM feature_type WHERE feature_type_id = 900001 $q$);
SELECT pg_temp.must_equal('V04 is_accessibility is derived from category (Comfort)', 'false',
    $q$ SELECT is_accessibility FROM feature_type WHERE feature_type_id = 900002 $q$);

-- 3. Relationships: each query walks foreign keys across several tables
SELECT pg_temp.must_equal('R01 inspector -> employee -> app_user (specialization)', 'T02-E2 T02 Inspector', $q$
    SELECT e.employee_number || ' ' || u.first_name || ' ' || u.last_name
    FROM inspector i JOIN employee e USING (user_id) JOIN app_user u USING (user_id)
    WHERE i.user_id = 900002 $q$);
SELECT pg_temp.must_equal('R02 community total population from demographic', '920', $q$
    SELECT sum(population_count) FROM demographic WHERE community_id = 900001 $q$);
SELECT pg_temp.must_equal('R03 community -> stop -> route -> transport mode', 'Local Bus/Low', $q$
    SELECT m.mode_name || '/' || m.capacity_class
    FROM community_stop cs
    JOIN route_serves_stop rs ON rs.stop_id = cs.stop_id
    JOIN route r ON r.route_id = rs.route_id
    JOIN transport_mode m ON m.mode_id = r.mode_id
    WHERE cs.community_id = 900001 $q$);
SELECT pg_temp.must_equal('R04 incident -> trip -> schedule -> route (D3: route is not stored twice)', 'T02-901', $q$
    SELECT r.route_number
    FROM incident_report ir JOIN trip t USING (trip_id) JOIN schedule s USING (schedule_id) JOIN route r ON r.route_id = s.route_id
    WHERE ir.incident_id = 900001 $q$);
SELECT pg_temp.must_equal('R05 trip delay in minutes (derived, not stored)', '7', $q$
    SELECT round(extract(epoch FROM (actual_arrival - scheduled_arrival)) / 60) FROM trip WHERE trip_id = 900001 $q$);
SELECT pg_temp.must_equal('R06 order -> finding -> inspection -> incident -> rider (traceability)', 't02.rider@example.com', $q$
    SELECT u.email
    FROM maintenance_order o
    JOIN inspection_finding f ON f.order_id = o.order_id
    JOIN inspection_incident ii ON ii.inspection_id = f.inspection_id
    JOIN incident_report ir ON ir.incident_id = ii.incident_id
    JOIN app_user u ON u.user_id = ir.rider_id
    WHERE o.order_id = 900001 $q$);
SELECT pg_temp.must_equal('R07 order targets the stop of its finding''s inspection (D4 cross-table rule)', '0', $q$
    SELECT count(*)
    FROM inspection_finding f
    JOIN inspection i USING (inspection_id)
    JOIN maintenance_order o USING (order_id)
    WHERE o.stop_id IS DISTINCT FROM i.stop_id $q$);
SELECT pg_temp.must_equal('R08 finding names a feature the inspected stop has (D2 cross-table rule)', '0', $q$
    SELECT count(*)
    FROM inspection_finding f
    JOIN inspection i USING (inspection_id)
    WHERE f.feature_type_id IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM stop_feature sf
                      WHERE sf.stop_id = i.stop_id AND sf.feature_type_id = f.feature_type_id) $q$);
SELECT pg_temp.must_equal('R09 proposal -> community, route, stop and evaluation', '1/1/1/Recommended', $q$
    SELECT (SELECT count(*) FROM proposal_community WHERE proposal_id = p.proposal_id) || '/' ||
           (SELECT count(*) FROM proposal_route WHERE proposal_id = p.proposal_id) || '/' ||
           (SELECT count(*) FROM proposal_stop WHERE proposal_id = p.proposal_id) || '/' ||
           (SELECT evaluation_result FROM evaluation WHERE proposal_id = p.proposal_id)
    FROM planning_proposal p WHERE p.proposal_id = 900001 $q$);
SELECT pg_temp.must_equal('R10 vehicle is wheelchair accessible (derived from vehicle_feature)', 'true', $q$
    SELECT EXISTS (SELECT 1 FROM vehicle_feature vf JOIN feature_type ft USING (feature_type_id)
                   WHERE vf.vehicle_id = 900001 AND ft.is_accessibility) $q$);

-- 4. Invalid rows: every statement below must be REJECTED by the database
-- primary keys and unique keys
SELECT pg_temp.must_fail('N01 duplicate primary key (app_user)', '23505', $q$
    INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
    OVERRIDING SYSTEM VALUE VALUES (900001, 'A', 'B', 't02.other@example.com', '2026-09-01 09:00', 'x') $q$);
SELECT pg_temp.must_fail('N02 duplicate composite primary key (demographic)', '23505', $q$
    INSERT INTO demographic VALUES (900001, '65+', 'Female', 'With Disability', 5) $q$);
SELECT pg_temp.must_fail('N03 duplicate composite primary key (route_serves_stop)', '23505', $q$
    INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id) VALUES (900001, 1, 900002) $q$);
SELECT pg_temp.must_fail('N04 duplicate UNIQUE value (app_user.email)', '23505', $q$
    INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'A', 'B', 't02.rider@example.com', '2026-09-01 09:00', 'x') $q$);
SELECT pg_temp.must_fail('N05 duplicate UNIQUE value (stop.stop_code)', '23505', $q$
    INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'T02-S1', 'copy', 'Bus Stop', 51.0, -114.0) $q$);
-- foreign keys
SELECT pg_temp.must_fail('N06 foreign key: employee without an app_user', '23503', $q$
    INSERT INTO employee (user_id, employee_number) VALUES (999999, 'T02-NOUSER') $q$);
SELECT pg_temp.must_fail('N07 foreign key: route with an unknown transport mode', '23503', $q$
    INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'X', 'X', 'Active', 999999, 900001) $q$);
SELECT pg_temp.must_fail('N08 foreign key: provider with an unknown postal code', '23503', $q$
    INSERT INTO provider (provider_id, provider_name, contact_email, street, postal_code)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'X', 'x@example.com', '1 X St', 'A1A 1A1') $q$);
SELECT pg_temp.must_fail('N09 foreign key: a stop that has an inspection cannot be deleted', '23503', $q$
    DELETE FROM stop WHERE stop_id = 900001 $q$);
SELECT pg_temp.must_fail('N10 foreign key: only an inspector can conduct an inspection', '23503', $q$
    INSERT INTO inspection (inspection_id, inspection_date, inspection_type, inspector_id, stop_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-02 10:00', 'Routine', 900001, 900001) $q$);
-- NOT NULL
SELECT pg_temp.must_fail('N11 NOT NULL: app_user.first_name', '23502', $q$
    INSERT INTO app_user (user_id, last_name, email, registered_at, password_hash)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'B', 't02.nn@example.com', '2026-09-01 09:00', 'x') $q$);
SELECT pg_temp.must_fail('N12 NOT NULL: maintenance_order needs a worker (V003)', '23502', $q$
    INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, stop_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-03 09:00', 'x', 'Low', 'Open', 900001) $q$);
-- CHECK: allowed values and formats
SELECT pg_temp.must_fail('N13 CHECK: age_group outside the list', '23514', $q$
    INSERT INTO demographic VALUES (900001, 'Adult', 'Female', 'With Disability', 5) $q$);
SELECT pg_temp.must_fail('N14 CHECK: values are case-sensitive (with disability)', '23514', $q$
    INSERT INTO demographic VALUES (900001, '0-14', 'Female', 'with disability', 5) $q$);
SELECT pg_temp.must_fail('N15 CHECK: negative population', '23514', $q$
    INSERT INTO demographic VALUES (900001, '0-14', 'Female', 'With Disability', -1) $q$);
SELECT pg_temp.must_fail('N16 CHECK: postal code format (lower case)', '23514', $q$
    INSERT INTO postal_area VALUES ('t2p 2m5', 'Calgary', 'AB') $q$);
SELECT pg_temp.must_fail('N17 CHECK: latitude out of range', '23514', $q$
    INSERT INTO community (community_id, community_name, latitude, longitude)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'X', 95.0, -114.0) $q$);
SELECT pg_temp.must_fail('N18 CHECK: email format', '23514', $q$
    INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'A', 'B', 'not-an-email', '2026-09-01 09:00', 'x') $q$);
SELECT pg_temp.must_fail('N19 CHECK: registration date in the future', '23514', $q$
    INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'A', 'B', 't02.future@example.com', '2999-01-01 00:00', 'x') $q$);
SELECT pg_temp.must_fail('N20 CHECK: schedule frequency must be above zero', '23514', $q$
    INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, route_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'Weekday', 0, '06:00', '22:00', '2026-01-01', 900001) $q$);
SELECT pg_temp.must_fail('N21 CHECK: schedule ends before it starts', '23514', $q$
    INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'Weekday', 10, '06:00', '22:00', '2026-06-01', '2026-01-01', 900001) $q$);
SELECT pg_temp.must_fail('N22 CHECK: evaluation score above 100', '23514', $q$
    INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-10', 150, 1000.00, 'Recommended', 900001, 900001) $q$);
-- CHECK: business rules across columns
SELECT pg_temp.must_fail('N23 CHECK: Completed trip without actual arrival (R12)', '23514', $q$
    INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, schedule_id, vehicle_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-01', 'Completed', '2026-10-01 09:00', '2026-10-01 09:40', '2026-10-01 09:01', 900001, 900001) $q$);
SELECT pg_temp.must_fail('N24 CHECK: trip In Progress without a vehicle', '23514', $q$
    INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, schedule_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-01', 'In Progress', '2026-10-01 09:00', '2026-10-01 09:40', '2026-10-01 09:01', 900001) $q$);
SELECT pg_temp.must_fail('N25 CHECK: scheduled arrival before departure', '23514', $q$
    INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, schedule_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-01', 'Scheduled', '2026-10-01 09:40', '2026-10-01 09:00', 900001) $q$);
SELECT pg_temp.must_fail('N26 CHECK: incident with both a trip and a route (D3)', '23514', $q$
    INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, trip_id, route_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'Delay', '2026-10-01 09:00', 'x', 'Submitted', 900004, 900001, 900001) $q$);
SELECT pg_temp.must_fail('N27 CHECK: incident with no stop, trip or route (R5)', '23514', $q$
    INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, 'Delay', '2026-10-01 09:00', 'x', 'Submitted', 900004) $q$);
SELECT pg_temp.must_fail('N28 CHECK: order for a stop AND a vehicle (D4)', '23514', $q$
    INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, stop_id, vehicle_id, maintenance_worker_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-03 09:00', 'x', 'Low', 'Open', 900001, 900001, 900003) $q$);
SELECT pg_temp.must_fail('N29 CHECK: order for neither a stop nor a vehicle (D4)', '23514', $q$
    INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, maintenance_worker_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-03 09:00', 'x', 'Low', 'Open', 900003) $q$);
SELECT pg_temp.must_fail('N30 CHECK: Completed order without a completion date', '23514', $q$
    INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, stop_id, maintenance_worker_id)
    OVERRIDING SYSTEM VALUE VALUES (900009, '2026-10-03 09:00', 'x', 'Low', 'Completed', 900001, 900003) $q$);
-- generated and identity columns
SELECT pg_temp.must_fail('N31 generated column cannot be written (is_accessibility)', '428C9', $q$
    UPDATE feature_type SET is_accessibility = true WHERE feature_type_id = 900002 $q$);
SELECT pg_temp.must_fail('N32 identity column cannot be set without OVERRIDING SYSTEM VALUE', '428C9', $q$
    INSERT INTO community (community_id, community_name, latitude, longitude) VALUES (900009, 'X', 51.0, -114.0) $q$);

-- 5. ON DELETE CASCADE: deleting a community removes its dependent rows, nothing else
DELETE FROM community WHERE community_id = 900001;
SELECT pg_temp.must_equal('C01 cascade removed demographic, community_stop, proposal_community', '0/0/0', $q$
    SELECT (SELECT count(*) FROM demographic WHERE community_id = 900001) || '/' ||
           (SELECT count(*) FROM community_stop WHERE community_id = 900001) || '/' ||
           (SELECT count(*) FROM proposal_community WHERE community_id = 900001) $q$);
SELECT pg_temp.must_equal('C02 cascade did not touch the stop or the proposal', '1/1', $q$
    SELECT (SELECT count(*) FROM stop WHERE stop_id = 900001) || '/' ||
           (SELECT count(*) FROM planning_proposal WHERE proposal_id = 900001) $q$);

-- 6. Summary, then undo everything
DO $$
DECLARE
    s t02_score;
BEGIN
    SELECT * INTO s FROM t02_score;
    RAISE NOTICE 'T02 RESULT: % passed, % failed', s.passed, s.failed;
END $$;

ROLLBACK;
