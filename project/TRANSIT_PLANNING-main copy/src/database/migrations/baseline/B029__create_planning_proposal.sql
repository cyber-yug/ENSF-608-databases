-- Baseline file: B029 of 034    Table: public.planning_proposal    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Planner's proposal for a transit improvement.
-- Needs  : B005 (planner)
-- Undo   : undo/UB029__create_planning_proposal.sql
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
    IF to_regclass('public.planning_proposal') IS NOT NULL THEN
        RAISE EXCEPTION 'Table planning_proposal already exists; B029 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['planner'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE planning_proposal (
    proposal_id     int GENERATED ALWAYS AS IDENTITY,
    title           varchar(150) NOT NULL,
    description     varchar(500) NULL,
    proposal_type   varchar(50)  NOT NULL,
    proposed_date   date         NOT NULL,
    proposal_status varchar(30)  NOT NULL,
    planner_id      int          NOT NULL,
    CONSTRAINT pk_planning_proposal PRIMARY KEY (proposal_id),
    CONSTRAINT fk_planning_proposal_planner FOREIGN KEY (planner_id)
        REFERENCES planner (user_id),
    CONSTRAINT ck_planning_proposal_type CHECK (proposal_type IN
        ('New Route', 'Route Change', 'Frequency Change', 'New Stop', 'Stop Upgrade', 'Accessibility Upgrade')),
    CONSTRAINT ck_planning_proposal_status CHECK (proposal_status IN
        ('Draft', 'Submitted', 'Under Evaluation', 'Approved', 'Rejected'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
