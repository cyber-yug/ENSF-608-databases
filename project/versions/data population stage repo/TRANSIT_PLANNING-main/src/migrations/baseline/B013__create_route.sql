-- Baseline file: B013 of 034    Table: public.route    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Transit route run by one provider using one transport mode.
-- Needs  : B010 (transport_mode), B012 (provider)
-- Undo   : undo/UB013__create_route.sql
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
    IF to_regclass('public.route') IS NOT NULL THEN
        RAISE EXCEPTION 'Table route already exists; B013 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['transport_mode', 'provider'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE route (
    route_id        int GENERATED ALWAYS AS IDENTITY,
    route_number    varchar(20)  NOT NULL,
    route_name      varchar(100) NOT NULL,
    route_status    varchar(30)  NOT NULL,
    mode_id         int          NOT NULL,
    provider_id     int          NOT NULL,
    CONSTRAINT pk_route PRIMARY KEY (route_id),
    CONSTRAINT fk_route_transport_mode FOREIGN KEY (mode_id)
        REFERENCES transport_mode (mode_id),
    CONSTRAINT fk_route_provider FOREIGN KEY (provider_id)
        REFERENCES provider (provider_id),
    CONSTRAINT ck_route_route_status CHECK (route_status IN ('Planned', 'Active', 'Suspended', 'Discontinued'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
