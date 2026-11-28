-- Baseline file: B009 of 034    Table: public.demographic    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Population of a community by age group, sex and disability status (weak entity).
-- Needs  : B008 (community)
-- Undo   : undo/UB009__create_demographic.sql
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
    IF to_regclass('public.demographic') IS NOT NULL THEN
        RAISE EXCEPTION 'Table demographic already exists; B009 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['community'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- Weak entity of COMMUNITY
CREATE TABLE demographic (
    community_id      int         NOT NULL,
    age_group         varchar(30) NOT NULL,
    sex               varchar(20) NOT NULL,
    disability_status varchar(30) NOT NULL,
    population_count  int         NOT NULL,
    CONSTRAINT pk_demographic PRIMARY KEY (community_id, age_group, sex, disability_status),
    CONSTRAINT fk_demographic_community FOREIGN KEY (community_id)
        REFERENCES community (community_id) ON DELETE CASCADE,
    CONSTRAINT ck_demographic_population_count CHECK (population_count >= 0),
    CONSTRAINT ck_demographic_age_group CHECK (age_group IN ('0-14', '15-24', '25-44', '45-64', '65+')),
    CONSTRAINT ck_demographic_sex CHECK (sex IN ('Female', 'Male', 'Other')),
    CONSTRAINT ck_demographic_disability_status CHECK (disability_status IN ('With Disability', 'Without Disability'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
