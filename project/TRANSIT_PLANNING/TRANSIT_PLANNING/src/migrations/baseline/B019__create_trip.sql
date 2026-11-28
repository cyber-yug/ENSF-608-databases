-- Baseline file: B019 of 034    Table: public.trip    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: One scheduled run of a route, with planned and actual times.
-- Needs  : B017 (schedule), B018 (vehicle)
-- Undo   : undo/UB019__create_trip.sql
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
    IF to_regclass('public.trip') IS NOT NULL THEN
        RAISE EXCEPTION 'Table trip already exists; B019 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['schedule', 'vehicle'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE trip (
    trip_id             int GENERATED ALWAYS AS IDENTITY,
    service_date        date         NOT NULL,
    trip_status         varchar(30)  NOT NULL,
    scheduled_departure timestamp(0) NOT NULL,
    scheduled_arrival   timestamp(0) NOT NULL,
    actual_departure    timestamp(0) NULL,
    actual_arrival      timestamp(0) NULL,
    passenger_count     int          NULL,
    schedule_id         int          NOT NULL,
    vehicle_id          int          NULL,      -- NULL only while Scheduled or if Cancelled
    CONSTRAINT pk_trip PRIMARY KEY (trip_id),
    CONSTRAINT fk_trip_schedule FOREIGN KEY (schedule_id)
        REFERENCES schedule (schedule_id),
    CONSTRAINT fk_trip_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id),
    CONSTRAINT ck_trip_trip_status CHECK (trip_status IN ('Scheduled', 'In Progress', 'Completed', 'Cancelled')),
    -- a trip that has run (or is running) must have a vehicle
    CONSTRAINT ck_trip_vehicle_assigned CHECK (vehicle_id IS NOT NULL
                                               OR trip_status IN ('Scheduled', 'Cancelled')),
    -- actual times must match the trip's progress
    CONSTRAINT ck_trip_actuals_by_status CHECK (
        (trip_status = 'Scheduled'   AND actual_departure IS NULL     AND actual_arrival IS NULL) OR
        (trip_status = 'In Progress' AND actual_departure IS NOT NULL AND actual_arrival IS NULL) OR
        (trip_status = 'Completed'   AND actual_departure IS NOT NULL AND actual_arrival IS NOT NULL) OR
        (trip_status = 'Cancelled'   AND actual_arrival IS NULL)),
    -- V004: actual times are recorded after they happen
    CONSTRAINT ck_trip_actuals_not_future CHECK (
        (actual_departure IS NULL OR actual_departure <= localtimestamp(0)) AND
        (actual_arrival   IS NULL OR actual_arrival   <= localtimestamp(0))),
    CONSTRAINT ck_trip_scheduled CHECK (scheduled_arrival > scheduled_departure),
    CONSTRAINT ck_trip_actual CHECK (actual_arrival IS NULL OR actual_departure IS NULL
                                     OR actual_arrival >= actual_departure),
    CONSTRAINT ck_trip_passenger_count CHECK (passenger_count IS NULL OR passenger_count >= 0)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
