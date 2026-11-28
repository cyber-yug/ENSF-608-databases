-- PostgreSQL feasibility test: original fictional sample records.
-- Run AFTER 01_create_tables.sql in a fresh, empty test database.
-- Run once. Your existing test databases already contain these records.
-- Expected totals: 2 communities, 2 stops, 3 connections.

BEGIN;

INSERT INTO public.community (community_id, community_name)
VALUES
    (1, 'Test Community A'),
    (2, 'Test Community B');

INSERT INTO public.stop (stop_id, stop_code, stop_name)
VALUES
    (101, 'TEST-101', 'Test Station'),
    (102, 'TEST-102', 'Test Library Stop');

INSERT INTO public.community_route_stop (community_id, stop_id)
VALUES
    (1, 101),
    (1, 102),
    (2, 101);

COMMIT;

-- Insert communities and stops before inserting their connections.
-- These names and associations are fictional and are for testing only.
