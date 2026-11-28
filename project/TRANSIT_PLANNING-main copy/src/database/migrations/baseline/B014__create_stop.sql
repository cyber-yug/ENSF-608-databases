-- Baseline file: B014 of 034    Table: public.stop    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Stop or station with its location.
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB014__create_stop.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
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
    IF to_regclass('public.stop') IS NOT NULL THEN
        RAISE EXCEPTION 'Table stop already exists; B014 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE stop (
    stop_id         int GENERATED ALWAYS AS IDENTITY,
    stop_code       varchar(30)   NOT NULL,
    stop_name       varchar(100)  NOT NULL,
    stop_type       varchar(30)   NULL,
    latitude        numeric(10,7) NOT NULL,
    longitude       numeric(10,7) NOT NULL,
    CONSTRAINT pk_stop PRIMARY KEY (stop_id),
    CONSTRAINT uq_stop_stop_code UNIQUE (stop_code),
    CONSTRAINT ck_stop_stop_type CHECK (stop_type IN
        ('Bus Stop', 'BRT Station', 'LRT Station', 'Subway Station',
         'Rail Station', 'Ferry Terminal', 'Transit Terminal')),
    CONSTRAINT ck_stop_latitude CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT ck_stop_longitude CHECK (longitude BETWEEN -180 AND 180)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
