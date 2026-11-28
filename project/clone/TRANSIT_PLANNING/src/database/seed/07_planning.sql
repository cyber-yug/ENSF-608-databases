-- Seed file 07: planning proposals and their evaluations
-- Tables : planning_proposal, evaluation, evaluation_comment,
--          proposal_community, proposal_route, proposal_stop
-- Rows   : 8 proposals, 6 evaluations, 8 comments, and the links below
-- Needs  : 06_incidents_inspections.sql
--
-- The proposals are MADE UP, but they are about real communities, real routes (found by
-- route number) and real stops (found by stop code). Proposal 8 is about the Green Line,
-- a real CTrain project that is still planned (route GL in 03).
-- Every proposal type and status is used. Since V004 every evaluation needs a score, a cost
-- and a result. The evaluating planner is never the one who wrote the proposal.
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.community_stop') IS NULL THEN
        RAISE EXCEPTION 'The seed files are written for schema version 4 (table community_stop). Run V002, V003 and V004 first.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.incident_report) THEN
        RAISE EXCEPTION '07_planning: run 06_incidents_inspections.sql first.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.planning_proposal) THEN
        RAISE EXCEPTION '07_planning: planning_proposal already has rows. The seed files only load into empty tables.';
    END IF;
END $$;

-- 1. planning_proposal
INSERT INTO public.planning_proposal (proposal_id, title, description, proposal_type,
                                      proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (1, 'More weekend trips for Cornerstone',    'Run route 136 every 20 minutes on Saturdays and Sundays',                 'Frequency Change',      '2026-09-10', 'Under Evaluation', 1),
       (2, 'Extend route 75 in Mahogany',           'Extend route 75 to serve the newer streets in south Mahogany',            'Route Change',          '2026-08-05', 'Approved',         4),
       (3, 'Evanston express to downtown',          'A new peak-hour express route from Evanston to the downtown core',        'New Route',             '2026-10-01', 'Submitted',        3),
       (4, 'Accessible stop on Symons Valley PY',   'Tactile paving, bench, shelter and lighting at Symons Valley PY @ Evanspark BV', 'Accessibility Upgrade', '2026-10-15', 'Approved',  2),
       (5, 'New stop on Cornerstone Heights',       'Add a stop on route 128 closer to the new homes',                         'New Stop',              '2026-09-12', 'Draft',            1),
       (6, 'Two new elevators at 8 Street SW Station', 'Replace the failing elevator at 8 Street SW Station with two new ones', 'Stop Upgrade',         '2026-11-07', 'Under Evaluation', 2),
       (7, 'Move route 1 off 17 Avenue SE',         'Run route 1 on 8 Avenue SE to save time',                                 'Route Change',          '2026-07-20', 'Rejected',         3),
       (8, 'Green Line feeder plan',                'Plan the bus routes that will connect to the Green Line when it opens',   'New Route',             '2026-11-14', 'Draft',            4);

-- 2. evaluation: drafts and the submitted proposal have none yet; proposal 2 has two
INSERT INTO public.evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost,
                               evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (1, '2026-09-25', 78.50,  420000.00, 'Recommended with Changes', 1, 2),
       (2, '2026-08-12', 70.00,  980000.00, 'Recommended with Changes', 2, 2),
       (3, '2026-08-20', 82.00,  860000.00, 'Recommended',              2, 1),
       (4, '2026-10-28', 91.25,  185000.00, 'Recommended',              4, 3),
       (5, '2026-07-30', 41.00,  650000.00, 'Not Recommended',          7, 1),
       (6, '2026-11-12', 88.00, 3200000.00, 'Recommended',              6, 4);

-- 3. evaluation_comment (evaluation 6 has none)
INSERT INTO public.evaluation_comment (evaluation_id, comment_text)
VALUES (1, 'Cornerstone has grown a lot since the 2019 census; check newer counts'),
       (1, 'Every 30 minutes on Sundays would cut the cost'),
       (2, 'Use the existing stops on Mahogany Boulevard where possible'),
       (3, 'Changes from the first evaluation were made; cost is lower'),
       (4, 'Low cost and fixes every open finding from the October audit'),
       (4, 'Coordinate the work with order 8'),
       (4, 'Check snow clearing for the new sidewalk'),
       (5, 'Saves 3 minutes but moves the route away from many seniors on 17 Avenue SE');

-- 4. What each proposal is about
INSERT INTO public.proposal_community (proposal_id, community_id)
VALUES (1, 12), (1, 9),
       (2, 11),
       (3, 10), (3, 1),
       (4, 10),
       (5, 12),
       (6, 1),
       (7, 6), (7, 7), (7, 1),
       (8, 1), (8, 2);

INSERT INTO public.proposal_route (proposal_id, route_id)
SELECT p.proposal_id, r.route_id
FROM (VALUES (1, '136'), (2, '75'), (4, '115'), (5, '128'), (6, '201'), (6, '202'), (7, '1'), (8, 'GL'))
     AS p(proposal_id, route_number)
JOIN public.route r ON r.route_number = p.route_number;

INSERT INTO public.proposal_stop (proposal_id, stop_id)
SELECT p.proposal_id, s.stop_id
FROM (VALUES (1, '1945'), (1, '8636'), (2, '3606'), (3, '7190'), (4, '7190'), (5, '2645'), (6, '6827'))
     AS p(proposal_id, stop_code)
JOIN public.stop s ON s.stop_code = p.stop_code;

SELECT setval(pg_get_serial_sequence('public.planning_proposal', 'proposal_id'), (SELECT max(proposal_id) FROM public.planning_proposal));
SELECT setval(pg_get_serial_sequence('public.evaluation', 'evaluation_id'),       (SELECT max(evaluation_id) FROM public.evaluation));

COMMIT;
