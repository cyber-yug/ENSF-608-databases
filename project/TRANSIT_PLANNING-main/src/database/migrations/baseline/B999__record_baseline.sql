-- Baseline file: B999 (support)    Object: one row in meta.schema_history    Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Close a baseline build. Checks that all 34 tables exist and then records the
--          baseline ONCE as version 1, the same version the single-file baseline records.
-- Needs  : B000 and B001 to B034.
-- Undo   : none. After this row exists the UB files refuse to run; to throw away a test
--          build, drop the whole test database.
-- Run on : the same local or test database the B files were run on.
BEGIN;

-- 1. Guards and verification
DO $$
DECLARE
    t       text;
    missing text := '';
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NULL THEN
        RAISE EXCEPTION 'meta.schema_history is missing: run B000__create_schema_history.sql first.';
    END IF;
    IF (SELECT type FROM meta.schema_history WHERE version = 1 AND success
        ORDER BY installed_rank DESC LIMIT 1) = 'BASELINE' THEN
        RAISE EXCEPTION 'The baseline (version 1) is already recorded. It must not be recorded twice.';
    END IF;
    FOREACH t IN ARRAY ARRAY[
        'app_user', 'employee', 'rider', 'rider_accessibility_need',
        'planner', 'inspector', 'maintenance_worker', 'community',
        'demographic', 'transport_mode', 'postal_area', 'provider',
        'route', 'stop', 'route_serves_stop', 'community_route_stop',
        'schedule', 'vehicle', 'trip', 'feature_type',
        'vehicle_feature', 'stop_feature', 'incident_report', 'inspection',
        'inspection_incident', 'inspection_note', 'maintenance_order', 'inspection_finding',
        'planning_proposal', 'evaluation', 'evaluation_comment', 'proposal_community',
        'proposal_route', 'proposal_route_stop'] LOOP
        IF to_regclass('public.' || t) IS NULL THEN
            missing := missing || ' ' || t;
        END IF;
    END LOOP;
    IF missing <> '' THEN
        RAISE EXCEPTION 'Cannot record the baseline; missing table(s):%', missing;
    END IF;
END $$;

-- 2. Log it: one row for the whole baseline, in the team's existing format
INSERT INTO meta.schema_history (version, description, type, script, notes, execution_time_ms, success)
VALUES (1, 'PostgreSQL baseline built from the 34 per-table files', 'BASELINE',
        'baseline/B001-B034',
        'Same structure as baseline_from_sqlserver.sql: 34 tables in public plus meta.schema_history. Built with B000, B001 to B034 and B999.',
        (extract(epoch FROM clock_timestamp() - now()) * 1000)::int, true);

COMMIT;

/* ---------- verification (read-only) ---------- */
SELECT installed_rank, version, type, script, installed_by, installed_on, success
FROM meta.schema_history
ORDER BY installed_rank;
