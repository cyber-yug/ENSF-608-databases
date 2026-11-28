-- Baseline file: B025 of 034    Table: public.inspection_incident    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Which incident reports an inspection responds to (M:N).
-- Needs  : B024 (inspection), B023 (incident_report)
-- Undo   : undo/UB025__create_inspection_incident.sql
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
    IF to_regclass('public.inspection_incident') IS NOT NULL THEN
        RAISE EXCEPTION 'Table inspection_incident already exists; B025 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['inspection', 'incident_report'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- V005: incident reports and inspections are many-to-many; no row = routine inspection
CREATE TABLE inspection_incident (
    inspection_id int NOT NULL,
    incident_id   int NOT NULL,
    CONSTRAINT pk_inspection_incident PRIMARY KEY (inspection_id, incident_id),
    CONSTRAINT fk_inspection_incident_inspection FOREIGN KEY (inspection_id)
        REFERENCES inspection (inspection_id) ON DELETE CASCADE,
    CONSTRAINT fk_inspection_incident_incident_report FOREIGN KEY (incident_id)
        REFERENCES incident_report (incident_id) ON DELETE CASCADE
);
-- the PK serves lookups by inspection_id; this index serves lookups by incident_id
CREATE INDEX ix_inspection_incident_incident_id ON inspection_incident (incident_id);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
