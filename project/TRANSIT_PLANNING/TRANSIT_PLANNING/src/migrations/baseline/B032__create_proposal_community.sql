-- Baseline file: B032 of 034    Table: public.proposal_community    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Communities a proposal targets (M:N).
-- Needs  : B029 (planning_proposal), B008 (community)
-- Undo   : undo/UB032__create_proposal_community.sql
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
    IF to_regclass('public.proposal_community') IS NOT NULL THEN
        RAISE EXCEPTION 'Table proposal_community already exists; B032 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['planning_proposal', 'community'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- M:N PLANNING_PROPOSAL-COMMUNITY
CREATE TABLE proposal_community (
    proposal_id     int NOT NULL,
    community_id    int NOT NULL,
    CONSTRAINT pk_proposal_community PRIMARY KEY (proposal_id, community_id),
    CONSTRAINT fk_proposal_community_planning_proposal FOREIGN KEY (proposal_id)
        REFERENCES planning_proposal (proposal_id) ON DELETE CASCADE,
    CONSTRAINT fk_proposal_community_community FOREIGN KEY (community_id)
        REFERENCES community (community_id) ON DELETE CASCADE
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
