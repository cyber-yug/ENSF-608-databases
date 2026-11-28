-- Baseline file: B027 of 034    Table: public.maintenance_order    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Repair work for exactly one stop or one vehicle (normalization D4).
-- Needs  : B014 (stop), B018 (vehicle), B007 (maintenance_worker)
-- Undo   : undo/UB027__create_maintenance_order.sql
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
    IF to_regclass('public.maintenance_order') IS NOT NULL THEN
        RAISE EXCEPTION 'Table maintenance_order already exists; B027 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['stop', 'vehicle', 'maintenance_worker'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- D4: no incident or finding FKs; exactly one target. V003: worker required, 'Assigned' retired
CREATE TABLE maintenance_order (
    order_id              int GENERATED ALWAYS AS IDENTITY,
    order_date            timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    description           varchar(500) NOT NULL,
    priority              varchar(20)  NOT NULL,
    order_status          varchar(30)  NOT NULL,
    date_completed        timestamp(0) NULL,
    stop_id               int          NULL,
    vehicle_id            int          NULL,
    maintenance_worker_id int          NOT NULL,
    CONSTRAINT pk_maintenance_order PRIMARY KEY (order_id),
    CONSTRAINT fk_maintenance_order_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT fk_maintenance_order_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id),
    CONSTRAINT fk_maintenance_order_maintenance_worker FOREIGN KEY (maintenance_worker_id)
        REFERENCES maintenance_worker (user_id),
    -- D4: each order targets exactly one stop or one vehicle
    CONSTRAINT ck_maintenance_order_one_target CHECK (
        (stop_id IS NOT NULL AND vehicle_id IS NULL) OR
        (stop_id IS NULL AND vehicle_id IS NOT NULL)),
    CONSTRAINT ck_maintenance_order_priority CHECK (priority IN ('Low', 'Medium', 'High', 'Urgent')),
    CONSTRAINT ck_maintenance_order_status CHECK (order_status IN
        ('Open', 'In Progress', 'Completed', 'Cancelled')),
    -- date_completed is filled exactly when the order is Completed
    CONSTRAINT ck_maintenance_order_completion CHECK (
        (order_status = 'Completed'  AND date_completed IS NOT NULL) OR
        (order_status <> 'Completed' AND date_completed IS NULL)),
    CONSTRAINT ck_maintenance_order_completed CHECK (date_completed IS NULL OR date_completed >= order_date),
    CONSTRAINT ck_maintenance_order_completed_not_future CHECK (date_completed IS NULL
                                                                OR date_completed <= localtimestamp(0))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
