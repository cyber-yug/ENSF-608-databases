-- Baseline file: B017 of 034    Table: public.schedule    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: When and how often a route runs.
-- Needs  : B013 (route)
-- Undo   : undo/UB017__create_schedule.sql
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
    IF to_regclass('public.schedule') IS NOT NULL THEN
        RAISE EXCEPTION 'Table schedule already exists; B017 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['route'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE schedule (
    schedule_id     int GENERATED ALWAYS AS IDENTITY,
    day_type        varchar(30) NOT NULL,
    frequency       int         NOT NULL,
    start_time      time(0)     NOT NULL,
    end_time        time(0)     NOT NULL,
    effective_start date        NOT NULL,
    effective_end   date        NULL,          -- NULL = open-ended
    route_id        int         NOT NULL,
    CONSTRAINT pk_schedule PRIMARY KEY (schedule_id),
    CONSTRAINT fk_schedule_route FOREIGN KEY (route_id)
        REFERENCES route (route_id),
    CONSTRAINT ck_schedule_day_type CHECK (day_type IN ('Weekday', 'Saturday', 'Sunday', 'Holiday')),
    CONSTRAINT ck_schedule_frequency CHECK (frequency > 0),
    CONSTRAINT ck_schedule_effective CHECK (effective_end IS NULL OR effective_end >= effective_start)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
