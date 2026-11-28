-- Baseline file: B024 of 034    Table: public.inspection    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Inspection of one stop by one inspector.
-- Needs  : B006 (inspector), B014 (stop)
-- Undo   : undo/UB024__create_inspection.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
DECLARE
    parent text;
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NULL THEN
        RAISE EXCEPTION 'meta.schema_history is missing: run B000__create_schema_history.sql first.';
    END IF;
    IF (SELECT type FROM meta.schema_history WHERE version = 1 AND success
        ORDER BY installed_rank DESC LIMIT 1) = 'BASELINE' THEN
        RAISE EXCEPTION 'The baseline (version 1) is already applied in this database. Do not run the B files here.';
    END IF;
    IF to_regclass('public.inspection') IS NOT NULL THEN
        RAISE EXCEPTION 'Table inspection already exists; B024 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['inspector', 'stop'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- V005: no incident column; links to incidents live in inspection_incident
CREATE TABLE inspection (
    inspection_id     int GENERATED ALWAYS AS IDENTITY,
    inspection_date   timestamp(0) NOT NULL,
    inspection_type   varchar(50)  NOT NULL,
    overall_condition varchar(50)  NULL,
    inspector_id      int          NOT NULL,
    stop_id           int          NOT NULL,
    CONSTRAINT pk_inspection PRIMARY KEY (inspection_id),
    CONSTRAINT fk_inspection_inspector FOREIGN KEY (inspector_id)
        REFERENCES inspector (user_id),
    CONSTRAINT fk_inspection_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT ck_inspection_type CHECK (inspection_type IN
        ('Routine', 'Incident Response', 'Follow-up', 'Accessibility Audit')),
    CONSTRAINT ck_inspection_overall_condition CHECK (overall_condition IN ('Good', 'Fair', 'Poor', 'Critical'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
