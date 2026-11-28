-- Baseline file: B018 of 034    Table: public.vehicle    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Vehicle owned by a provider.
-- Needs  : B012 (provider), B010 (transport_mode)
-- Undo   : undo/UB018__create_vehicle.sql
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
    IF to_regclass('public.vehicle') IS NOT NULL THEN
        RAISE EXCEPTION 'Table vehicle already exists; B018 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['provider', 'transport_mode'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE vehicle (
    vehicle_id        int GENERATED ALWAYS AS IDENTITY,
    fleet_number      varchar(30) NOT NULL,
    model_year        int         NULL,
    fuel_type         varchar(30) NULL,
    vehicle_status    varchar(30) NOT NULL,
    vehicle_type      varchar(50) NOT NULL,
    seating_capacity  int         NOT NULL,
    standing_capacity int         NOT NULL,
    provider_id       int         NOT NULL,
    mode_id           int         NOT NULL,
    CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
    CONSTRAINT uq_vehicle_fleet_number UNIQUE (fleet_number),
    CONSTRAINT fk_vehicle_provider FOREIGN KEY (provider_id)
        REFERENCES provider (provider_id),
    CONSTRAINT fk_vehicle_transport_mode FOREIGN KEY (mode_id)
        REFERENCES transport_mode (mode_id),
    CONSTRAINT ck_vehicle_fuel_type CHECK (fuel_type IN ('Diesel', 'Hybrid', 'Electric', 'CNG', 'Gasoline')),
    CONSTRAINT ck_vehicle_vehicle_status CHECK (vehicle_status IN
        ('In Service', 'Out of Service', 'Under Maintenance', 'Retired')),
    CONSTRAINT ck_vehicle_vehicle_type CHECK (vehicle_type IN
        ('Minibus', 'Standard Bus', 'Articulated Bus', 'Light Rail Vehicle',
         'Subway Car', 'Commuter Rail Car', 'Ferry')),
    CONSTRAINT ck_vehicle_model_year CHECK (model_year IS NULL OR model_year BETWEEN 1950 AND 2100),
    CONSTRAINT ck_vehicle_capacity CHECK (seating_capacity >= 0 AND standing_capacity >= 0)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
