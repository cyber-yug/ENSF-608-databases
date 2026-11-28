-- Baseline file: B028 of 034    Table: public.inspection_finding    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Problem found during an inspection (weak entity; normalization D2 and D4).
-- Needs  : B024 (inspection), B020 (feature_type), B027 (maintenance_order)
-- Undo   : undo/UB028__create_inspection_finding.sql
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
    IF to_regclass('public.inspection_finding') IS NOT NULL THEN
        RAISE EXCEPTION 'Table inspection_finding already exists; B028 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['inspection', 'feature_type', 'maintenance_order'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- Weak entity of INSPECTION. D2 (feature by type only) and D4 (order_id)
CREATE TABLE inspection_finding (
    inspection_id   int          NOT NULL,
    finding_number  int          NOT NULL,
    description     varchar(500) NOT NULL,
    severity        varchar(20)  NOT NULL,
    finding_status  varchar(30)  NOT NULL,
    feature_type_id int          NULL,      -- NULL = not about a specific feature
    order_id        int          NULL,      -- NULL until an order is issued
    CONSTRAINT pk_inspection_finding PRIMARY KEY (inspection_id, finding_number),
    CONSTRAINT fk_inspection_finding_inspection FOREIGN KEY (inspection_id)
        REFERENCES inspection (inspection_id) ON DELETE CASCADE,
    CONSTRAINT fk_inspection_finding_feature_type FOREIGN KEY (feature_type_id)
        REFERENCES feature_type (feature_type_id),
    CONSTRAINT fk_inspection_finding_maintenance_order FOREIGN KEY (order_id)
        REFERENCES maintenance_order (order_id),
    CONSTRAINT ck_inspection_finding_number CHECK (finding_number >= 1),
    CONSTRAINT ck_inspection_finding_severity CHECK (severity IN ('Low', 'Medium', 'High', 'Critical')),
    CONSTRAINT ck_inspection_finding_status CHECK (finding_status IN ('Open', 'Resolved', 'Dismissed'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
