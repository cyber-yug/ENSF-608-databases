-- Baseline file: B023 of 034    Table: public.incident_report    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Report submitted by a rider about a stop, a trip or a route (normalization D3).
-- Needs  : B003 (rider), B014 (stop), B019 (trip), B013 (route)
-- Undo   : undo/UB023__create_incident_report.sql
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
    IF to_regclass('public.incident_report') IS NOT NULL THEN
        RAISE EXCEPTION 'Table incident_report already exists; B023 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['rider', 'stop', 'trip', 'route'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- D3: route_id only when there is no trip
CREATE TABLE incident_report (
    incident_id       int GENERATED ALWAYS AS IDENTITY,
    incident_category varchar(50)  NOT NULL,
    reported_at       timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    description       varchar(500) NOT NULL,
    report_status     varchar(30)  NOT NULL,
    rider_id          int          NOT NULL,
    stop_id           int          NULL,
    trip_id           int          NULL,
    route_id          int          NULL,
    CONSTRAINT pk_incident_report PRIMARY KEY (incident_id),
    CONSTRAINT fk_incident_report_rider FOREIGN KEY (rider_id)
        REFERENCES rider (user_id),
    CONSTRAINT fk_incident_report_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT fk_incident_report_trip FOREIGN KEY (trip_id)
        REFERENCES trip (trip_id),
    CONSTRAINT fk_incident_report_route FOREIGN KEY (route_id)
        REFERENCES route (route_id),
    CONSTRAINT ck_incident_report_category CHECK (incident_category IN
        ('Safety', 'Accessibility', 'Damage', 'Cleanliness', 'Delay', 'Crowding', 'Other')),
    CONSTRAINT ck_incident_report_status CHECK (report_status IN
        ('Submitted', 'Under Review', 'Resolved', 'Rejected')),
    CONSTRAINT ck_incident_report_reported_not_future CHECK (reported_at <= localtimestamp(0)),   -- V004
    -- D3: a trip already determines its route (trip -> schedule -> route)
    CONSTRAINT ck_incident_report_trip_or_route CHECK (trip_id IS NULL OR route_id IS NULL),
    -- R5: an incident must be about a stop, a trip or a route
    CONSTRAINT ck_incident_report_has_location CHECK (stop_id IS NOT NULL OR trip_id IS NOT NULL
                                                      OR route_id IS NOT NULL)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
