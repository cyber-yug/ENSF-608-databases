-- Baseline file: B010 of 034    Table: public.transport_mode    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Type of public transport and its capacity class.
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB010__create_transport_mode.sql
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
    IF to_regclass('public.transport_mode') IS NOT NULL THEN
        RAISE EXCEPTION 'Table transport_mode already exists; B010 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE transport_mode (
    mode_id         int GENERATED ALWAYS AS IDENTITY,
    mode_name       varchar(50) NOT NULL,
    capacity_class  varchar(30) NOT NULL,
    CONSTRAINT pk_transport_mode PRIMARY KEY (mode_id),
    CONSTRAINT uq_transport_mode_mode_name UNIQUE (mode_name),
    CONSTRAINT ck_transport_mode_mode_name CHECK (mode_name IN
        ('Local Bus', 'Bus Rapid Transit (BRT)', 'Light Rail Transit (LRT)',
         'Metro/Subway', 'Commuter Rail', 'Ferry')),
    CONSTRAINT ck_transport_mode_capacity_class CHECK (capacity_class IN ('Low', 'High'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
