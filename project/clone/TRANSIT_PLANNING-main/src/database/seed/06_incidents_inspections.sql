-- Seed file 06: incident reports, inspections and maintenance
-- Tables : incident_report, inspection, inspection_incident, inspection_note,
--          maintenance_order, inspection_finding
-- Rows   : 24 incidents, 15 inspections, 11 inspection-incident links, 13 notes,
--          15 maintenance orders, 17 findings
-- Needs  : 05_features.sql
--
-- The PLACES are real: stops are found by their real Calgary Transit stop code, routes by
-- their real route number, and trips by route number and real scheduled departure time.
-- The EVENTS are made up: no incident, inspection or work order here really happened.
-- Calgary Transit does not publish such records, and they would contain personal data.
--
-- Stories that connect across tables:
--   8 Street SW Station elevator : incident 1 -> inspections 2, 3 -> order 1 (completed)
--                                  incidents 2, 23 -> inspection 4 -> order 2 (in progress)
--   44th Street SE Station lights: incident 3 -> inspections 5, 15 -> orders 3, 4
--   Evanston stop audit          : incident 10 -> inspection 7 -> order 8 (still open)
-- Incidents about a trip point to trips that are really late, full or cancelled in 04.
--
-- Rules the data keeps although the database does not enforce them (see 99_check_seed.sql):
--   an incident linked to an inspection is at the inspected stop (team question 2),
--   an order made from a finding is for the inspected stop (team question 5), and
--   one order can fix several findings of one inspection (orders 3 and 8; Tirth's item 3).
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.community_stop') IS NULL THEN
        RAISE EXCEPTION 'The seed files are written for schema version 4 (table community_stop). Run V002, V003 and V004 first.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.trip) OR NOT EXISTS (SELECT 1 FROM public.feature_type) THEN
        RAISE EXCEPTION '06_incidents_inspections: run 04_service.sql and 05_features.sql first.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.incident_report) OR EXISTS (SELECT 1 FROM public.inspection)
       OR EXISTS (SELECT 1 FROM public.maintenance_order) THEN
        RAISE EXCEPTION '06_incidents_inspections: tables already have rows. The seed files only load into empty tables.';
    END IF;
END $$;

-- Helper for this file only: find a trip by route number and scheduled departure.
-- pg_temp means the function disappears when you close the connection.
-- It stops with an error unless exactly one trip matches, so a story can never silently
-- point to the wrong trip (two trips of a route can leave at the same minute in opposite
-- directions).
CREATE FUNCTION pg_temp.trip_at(p_route text, p_departure timestamp) RETURNS int
LANGUAGE plpgsql STABLE AS $$
DECLARE
    found_ids int[];
BEGIN
    SELECT array_agg(t.trip_id) INTO found_ids
    FROM public.trip t
    JOIN public.schedule s USING (schedule_id)
    JOIN public.route r USING (route_id)
    WHERE r.route_number = p_route AND t.scheduled_departure = p_departure;
    IF coalesce(array_length(found_ids, 1), 0) <> 1 THEN
        RAISE EXCEPTION 'Route % at %: expected exactly one trip, found %.',
                        p_route, p_departure, coalesce(array_length(found_ids, 1), 0);
    END IF;
    RETURN found_ids[1];
END $$;

-- 1. incident_report. Every category and status is used, and every allowed kind of location:
--    stop only, trip only, route only, stop + trip, stop + route.
INSERT INTO public.incident_report (incident_id, incident_category, reported_at, description,
                                    report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
SELECT i.id, i.category, i.reported::timestamp(0), i.description, i.status, i.rider_id,
       s.stop_id,
       CASE WHEN i.trip_route IS NOT NULL THEN pg_temp.trip_at(i.trip_route, i.trip_departure::timestamp) END,
       r.route_id
FROM (VALUES
    ( 1, 'Accessibility', '2026-10-03 08:12', 'Elevator at 8 Street SW Station is out of order; no step-free way to the platform', 'Resolved',     15, '6827', NULL,  NULL,               NULL),
    ( 2, 'Accessibility', '2026-11-05 09:40', 'Elevator at 8 Street SW Station is broken again',                                   'Under Review', 24, '6827', NULL,  NULL,               NULL),
    ( 3, 'Safety',        '2026-11-06 22:15', 'Most platform lights are out at 44th Street SE Station; very dark at night',        'Resolved',     21, '9816', NULL,  NULL,               NULL),
    ( 4, 'Delay',         '2026-11-10 18:40', 'Route 1 bus arrived almost 20 minutes late in the evening rush',                    'Resolved',     22, NULL,   '1',   '2026-11-10 17:35', NULL),
    ( 5, 'Crowding',      '2026-11-09 09:05', 'Blue Line train was full in the morning and I could not board with a stroller',     'Resolved',     17, NULL,   '202', '2026-11-09 08:11', NULL),
    ( 6, 'Damage',        '2026-11-08 19:20', 'Shelter glass smashed at 36th Street SE Station',                                   'Resolved',     16, '9808', NULL,  NULL,               NULL),
    ( 7, 'Cleanliness',   '2026-11-12 18:10', 'Spilled drink and garbage on the bus floor (duplicate of a staff report)',          'Rejected',     28, NULL,   '7',   '2026-11-12 17:11', NULL),
    ( 8, 'Accessibility', '2026-11-12 08:45', 'Wheelchair ramp on the bus would not come out; I had to wait for the next bus',      'Under Review', 32, NULL,   '1',   '2026-11-12 07:43', NULL),
    ( 9, 'Other',         '2026-11-03 07:05', 'Route 59 buses come bunched together: none for 25 minutes, then two at once',       'Submitted',    20, NULL,   NULL,  NULL,               '59'),
    (10, 'Accessibility', '2026-10-09 16:30', 'No tactile paving, bench or shelter at Symons Valley PY @ Evanspark BV; hard to use with a cane', 'Under Review', 29, '7190', NULL, NULL,   NULL),
    (11, 'Delay',         '2026-11-12 08:30', 'MAX Orange arrived almost 20 minutes late in the morning',                          'Resolved',     31, NULL,   'MO',  '2026-11-12 07:00', NULL),
    (12, 'Safety',        '2026-11-10 18:05', 'Aggressive passenger on MAX Purple near 52nd Street SE; nobody stepped in',         'Under Review', 19, '9815', 'MP',  '2026-11-10 17:13', NULL),
    (13, 'Damage',        '2026-11-09 08:20', 'Real-time arrival screen at Brentwood Station is blank',                            'Resolved',     26, '6815', NULL,  NULL,               NULL),
    (14, 'Accessibility', '2026-11-01 10:00', 'Audio stop announcements not working at Bridgeland - Memorial Station on the Blue Line', 'Under Review', 18, '6814', NULL, NULL,          '202'),
    (15, 'Cleanliness',   '2026-10-28 14:30', 'Graffiti on the walls of Victoria Park / Stampede Station',                         'Resolved',     25, '6807', NULL,  NULL,               NULL),
    (16, 'Crowding',      '2026-11-05 18:00', 'MAX Orange is too crowded in the evening',                                          'Submitted',    33, NULL,   NULL,  NULL,               'MO'),
    (17, 'Other',         '2026-11-15 11:00', 'Route 136 runs too rarely on weekends; please add trips for Cornerstone',           'Submitted',    30, '1945', NULL,  NULL,               NULL),
    (18, 'Safety',        '2026-11-12 06:40', 'Icy platform at Tuscany Station, not salted',                                       'Resolved',     24, '3641', NULL,  NULL,               NULL),
    (19, 'Delay',         '2026-11-13 18:10', 'Route 124 bus broke down in Evanston and I waited a long time for the next one',    'Resolved',     23, NULL,   '124', '2026-11-13 17:15', NULL),
    (20, 'Accessibility', '2026-07-02 09:00', 'No bench or shelter at Mahogany BV @ Marine DR; a long cold wait for seniors',       'Submitted',    30, '3606', NULL,  NULL,               NULL),
    (21, 'Damage',        '2026-11-12 13:10', 'Torn seat on the MAX Orange bus',                                                   'Submitted',    27, NULL,   'MO',  '2026-11-12 12:05', NULL),
    (22, 'Accessibility', '2026-09-18 08:00', 'Curb ramp at Bowness Terminal is flooded after rain',                               'Resolved',     15, '5027', NULL,  NULL,               NULL),
    (23, 'Accessibility', '2026-11-05 17:50', 'The 8 Street SW Station elevator makes a grinding noise',                           'Under Review', 20, '6827', NULL,  NULL,               NULL),
    (24, 'Delay',         '2026-11-11 06:10', 'Red Line holiday morning train was 12 minutes late',                                'Submitted',    21, NULL,   '201', '2026-11-11 05:40', NULL)
) AS i(id, category, reported, description, status, rider_id, stop_code, trip_route, trip_departure, route_number)
LEFT JOIN public.stop  s ON s.stop_code = i.stop_code
LEFT JOIN public.route r ON r.route_number = i.route_number;

-- Stop if a lookup found nothing (for example after the feed was refreshed).
DO $$
BEGIN
    IF (SELECT count(trip_id) FROM public.incident_report) <> 9
       OR (SELECT count(stop_id) FROM public.incident_report) <> 14
       OR (SELECT count(route_id) FROM public.incident_report) <> 3 THEN
        RAISE EXCEPTION '06_incidents_inspections: a stop, route or trip lookup found nothing. Check the codes and times.';
    END IF;
END $$;

-- 2. inspection. Inspection 11 was done by inspector 9 after her certificate ran out
--    (2026-08-31). That is on purpose, as a case for a data-quality query.
INSERT INTO public.inspection (inspection_id, inspection_date, inspection_type, overall_condition,
                               inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
SELECT n.id, n.done::timestamp(0), n.kind, n.cond, n.inspector_id, s.stop_id
FROM (VALUES ( 1, '2026-09-15 10:00', 'Routine',             'Good',     5, '6827'),
             ( 2, '2026-10-04 09:00', 'Incident Response',   'Critical', 5, '6827'),
             ( 3, '2026-10-20 14:00', 'Follow-up',           'Fair',     6, '6827'),
             ( 4, '2026-11-06 10:30', 'Incident Response',   'Poor',     7, '6827'),
             ( 5, '2026-11-07 21:30', 'Incident Response',   'Poor',     8, '9816'),
             ( 6, '2026-10-12 11:00', 'Accessibility Audit', 'Fair',     7, '6815'),
             ( 7, '2026-10-13 13:00', 'Accessibility Audit', 'Poor',     7, '7190'),
             ( 8, '2026-11-02 15:00', 'Routine',             'Good',     6, '6820'),
             ( 9, '2026-11-09 09:30', 'Incident Response',   'Fair',     5, '9808'),
             (10, '2026-11-10 10:00', 'Incident Response',   'Fair',     8, '6815'),
             (11, '2026-09-20 10:00', 'Incident Response',   'Fair',     9, '5027'),
             (12, '2026-11-12 08:00', 'Incident Response',   'Good',     6, '3641'),
             (13, '2026-11-14 10:00', 'Accessibility Audit', 'Poor',       7, '3606'),
             (14, '2026-11-03 12:00', 'Routine',             'Good',     8, '6807'),
             (15, '2026-11-13 14:00', 'Follow-up',           'Fair',     5, '9816'))
     AS n(id, done, kind, cond, inspector_id, stop_code)
JOIN public.stop s ON s.stop_code = n.stop_code;

-- 3. inspection_incident (many-to-many)
INSERT INTO public.inspection_incident (inspection_id, incident_id)
VALUES ( 2,  1), ( 3,  1),
       ( 4,  2), ( 4, 23),
       ( 5,  3), (15,  3),
       ( 7, 10),
       ( 9,  6),
       (10, 13),
       (11, 22),
       (12, 18);

-- 4. inspection_note
INSERT INTO public.inspection_note (inspection_id, note)
VALUES ( 2, 'Elevator car stuck between floors; out-of-service sign posted'),
       ( 2, 'Shuttle requested for wheelchair users until the repair'),
       ( 3, 'Elevator works again; door sensor still slow to react'),
       ( 4, 'Same elevator failed again; motor overheating is suspected'),
       ( 4, 'Recommend a study on replacing the elevator'),
       ( 5, 'Most platform lights are out on the westbound side'),
       ( 6, 'Ramp slope is fine; arrival display goes blank now and then'),
       ( 7, 'No tactile paving, no shelter and no bench'),
       ( 7, 'Stop is on a busy parkway with no sidewalk on one side'),
       ( 9, 'Broken glass panel; sharp edges taped off'),
       (11, 'Certificate renewal was still pending at the time of the visit'),
       (12, 'Platform had been salted when I arrived; no ice found'),
       (15, 'New lights installed; two fixtures still flicker');

-- 5. maintenance_order: exactly one stop OR one vehicle. Vehicles are found by fleet number,
--    or as the vehicle that drove a trip from an incident (orders 9 and 13).
INSERT INTO public.maintenance_order (order_id, order_date, description, priority, order_status,
                                      date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
SELECT o.id, o.ordered::timestamp(0), o.description, o.priority, o.status, o.completed::timestamp(0),
       s.stop_id,
       CASE WHEN o.trip_route IS NOT NULL
            THEN (SELECT t.vehicle_id FROM public.trip t
                  WHERE t.trip_id = pg_temp.trip_at(o.trip_route, o.trip_departure::timestamp))
            ELSE v.vehicle_id
       END,
       o.worker_id
FROM (VALUES
    ( 1, '2026-10-04 11:00', 'Repair elevator door sensor and drive at 8 Street SW Station', 'Urgent', 'Completed',   '2026-10-18 16:00', '6827', NULL, NULL, NULL, 10),
    ( 2, '2026-11-06 12:00', 'Replace elevator motor at 8 Street SW Station',                'Urgent', 'In Progress', NULL,               '6827', NULL, NULL, NULL, 10),
    ( 3, '2026-11-08 08:00', 'Replace platform lighting and its control panel at 44th Street SE Station', 'High', 'Completed', '2026-11-12 15:00', '9816', NULL, NULL, NULL, 11),
    ( 4, '2026-11-13 15:00', 'Fix two flickering light fixtures at 44th Street SE Station', 'Medium', 'Open',        NULL,               '9816', NULL, NULL, NULL, 11),
    ( 5, '2026-11-09 11:00', 'Replace broken shelter glass panel at 36th Street SE Station', 'High',  'Completed',   '2026-11-10 13:00', '9808', NULL, NULL, NULL, 13),
    ( 6, '2026-10-12 13:00', 'Repair intermittent arrival display at Brentwood Station',    'Medium', 'Cancelled',   NULL,               '6815', NULL, NULL, NULL, 11),
    ( 7, '2026-11-10 12:00', 'Replace arrival display at Brentwood Station',                'Medium', 'Completed',   '2026-11-14 10:00', '6815', NULL, NULL, NULL, 11),
    ( 8, '2026-10-14 09:00', 'Install tactile paving and a bench at Symons Valley PY @ Evanspark BV', 'Low', 'Open', NULL,               '7190', NULL, NULL, NULL, 13),
    ( 9, '2026-11-12 10:00', 'Repair wheelchair ramp motor on the route 1 bus from incident 8', 'High', 'In Progress', NULL,             NULL, NULL, '1',  '2026-11-12 07:43', 12),
    (10, '2026-11-01 06:00', 'Traction motor inspection on LRV 2191',                       'High',   'In Progress', NULL,               NULL, '2191', NULL, NULL, 14),
    (11, '2026-10-20 08:00', 'Replace brake pads on bus 7991',                          'Medium', 'Open',        NULL,               NULL, '7991', NULL, NULL, 12),
    (12, '2026-09-02 10:00', 'Replace worn seats on articulated bus 9002',              'Low',    'Completed',   '2026-09-05 15:00', NULL, '9002', NULL, NULL, 12),
    (13, '2026-11-12 14:00', 'Replace torn seat on the MAX Orange bus from incident 21',    'Low',    'Open',        NULL,               NULL, NULL, 'MO', '2026-11-12 12:05', 12),
    (14, '2026-09-21 09:00', 'Clear blocked drain at the Bowness Terminal curb ramp',       'Low',    'Completed',   '2026-09-25 12:00', '5027', NULL, NULL, NULL, 13),
    (15, '2026-11-04 08:00', 'Repair battery cooling on electric bus 7990',             'Medium', 'In Progress', NULL,               NULL, '7990', NULL, NULL, 12)
) AS o(id, ordered, description, priority, status, completed, stop_code, fleet_number, trip_route, trip_departure, worker_id)
LEFT JOIN public.stop    s ON s.stop_code = o.stop_code
LEFT JOIN public.vehicle v ON v.fleet_number = o.fleet_number;

-- 6. inspection_finding (weak entity, numbered inside each inspection)
INSERT INTO public.inspection_finding (inspection_id, finding_number, description, severity,
                                       finding_status, feature_type_id, order_id)
VALUES ( 2, 1, 'Elevator out of service',                            'Critical', 'Resolved',     2,    1),
       ( 2, 2, 'No alternative step-free route signposted',          'Medium',   'Dismissed', NULL, NULL),
       ( 3, 1, 'Elevator door sensor slow to react',                 'Low',      'Resolved',     2,    1),
       ( 4, 1, 'Elevator motor overheating',                         'Critical', 'Open',         2,    2),
       ( 4, 2, 'Emergency call box next to the elevator not tested', 'Medium',   'Open',        13, NULL),
       ( 5, 1, 'Most platform lights out',                           'High',     'Resolved',    14,    3),
       ( 5, 2, 'Lighting control panel faulty',                      'High',     'Resolved',    14,    3),
       ( 6, 1, 'Arrival display goes blank now and then',            'Medium',   'Resolved',    15,    7),
       ( 7, 1, 'No tactile paving at the boarding area',             'High',     'Open',         3,    8),
       ( 7, 2, 'No bench or shelter',                                'Medium',   'Open',        10,    8),
       ( 7, 3, 'No sidewalk on one side of the parkway',             'High',     'Open',      NULL, NULL),
       ( 9, 1, 'Shelter glass panel broken',                         'High',     'Resolved',     9,    5),
       (10, 1, 'Arrival display blank',                              'Medium',   'Resolved',    15,    7),
       (11, 1, 'Drain blocked, water pooling at the curb ramp',      'Low',      'Resolved',     1,   14),
       (12, 1, 'No ice found at the time of inspection',             'Low',      'Dismissed', NULL, NULL),
       (13, 1, 'No accessibility features at this stop',             'High',     'Open',      NULL, NULL),
       (15, 1, 'Two light fixtures flicker',                         'Low',      'Open',        14,    4);

SELECT setval(pg_get_serial_sequence('public.incident_report', 'incident_id'),  (SELECT max(incident_id) FROM public.incident_report));
SELECT setval(pg_get_serial_sequence('public.inspection', 'inspection_id'),     (SELECT max(inspection_id) FROM public.inspection));
SELECT setval(pg_get_serial_sequence('public.maintenance_order', 'order_id'),   (SELECT max(order_id) FROM public.maintenance_order));

COMMIT;
