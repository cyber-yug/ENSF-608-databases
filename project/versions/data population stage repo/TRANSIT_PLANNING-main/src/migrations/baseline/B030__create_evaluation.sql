-- Baseline file: B030 of 034    Table: public.evaluation    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Planner's assessment of a planning proposal.
-- Needs  : B029 (planning_proposal), B005 (planner)
-- Undo   : undo/UB030__create_evaluation.sql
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
    IF to_regclass('public.evaluation') IS NOT NULL THEN
        RAISE EXCEPTION 'Table evaluation already exists; B030 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['planning_proposal', 'planner'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE evaluation (
    evaluation_id       int GENERATED ALWAYS AS IDENTITY,
    evaluation_date     date          NOT NULL,
    accessibility_score numeric(10,2) NULL,
    estimated_cost      numeric(14,2) NULL,
    evaluation_result   varchar(100)  NULL,
    proposal_id         int           NOT NULL,
    planner_id          int           NOT NULL,
    CONSTRAINT pk_evaluation PRIMARY KEY (evaluation_id),
    CONSTRAINT fk_evaluation_planning_proposal FOREIGN KEY (proposal_id)
        REFERENCES planning_proposal (proposal_id),
    CONSTRAINT fk_evaluation_planner FOREIGN KEY (planner_id)
        REFERENCES planner (user_id),
    CONSTRAINT ck_evaluation_score CHECK (accessibility_score BETWEEN 0 AND 100),
    CONSTRAINT ck_evaluation_result CHECK (evaluation_result IN
        ('Recommended', 'Recommended with Changes', 'Not Recommended')),
    CONSTRAINT ck_evaluation_cost CHECK (estimated_cost IS NULL OR estimated_cost >= 0)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
