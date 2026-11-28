-- Run this first on an empty local database after applying the baseline and V002 through V004.
-- Check with the team before loading it on Neon dev.
-- These are sample accounts for 14 staff and 20 riders. The names and contact details are fictional.
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.community_stop') IS NULL THEN
        RAISE EXCEPTION 'The seed files are written for schema version 4 (table community_stop). Run V002, V003 and V004 first.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.app_user) THEN
        RAISE EXCEPTION '01_users: app_user already has rows. The seed files only load into empty tables.';
    END IF;
END $$;

-- We give each account a fixed ID so the other seed files can refer to it.
-- The password hash is a placeholder based on the email address.
INSERT INTO public.app_user (user_id, first_name, last_name, email, phone, registered_at, password_hash)
OVERRIDING SYSTEM VALUE
SELECT id, first_name, last_name, email, phone, registered::timestamp(0),
       '$2b$12$seed.' || md5(email)
FROM (VALUES
    -- Planners (1 to 4)
    ( 1, 'Priya',    'Sharma',    'priya.sharma@transit.example.ca',    '403-555-0101', '2025-02-03 09:00'),
    ( 2, 'Daniel',   'Okafor',    'daniel.okafor@transit.example.ca',   '403-555-0102', '2025-02-03 09:15'),
    ( 3, 'Mei',      'Chen',      'mei.chen@transit.example.ca',        '403-555-0103', '2025-06-16 10:00'),
    ( 4, 'Lucas',    'Tremblay',  'lucas.tremblay@transit.example.ca',  NULL,           '2026-01-12 08:30'),
    -- Inspectors (5 to 9)
    ( 5, 'Aisha',    'Rahman',    'aisha.rahman@transit.example.ca',    '403-555-0105', '2025-03-10 09:00'),
    ( 6, 'Marco',    'Rossi',     'marco.rossi@transit.example.ca',     '403-555-0106', '2025-03-10 09:20'),
    ( 7, 'Hannah',   'Kowalski',  'hannah.kowalski@transit.example.ca', '403-555-0107', '2025-09-02 11:00'),
    ( 8, 'Samuel',   'Mensah',    'samuel.mensah@transit.example.ca',   NULL,           '2025-09-02 11:30'),
    ( 9, 'Olivia',   'Grant',     'olivia.grant@transit.example.ca',    '403-555-0109', '2024-11-18 13:00'),
    -- Maintenance workers (10 to 14)
    (10, 'Harjit',   'Gill',      'harjit.gill@transit.example.ca',     '403-555-0110', '2024-08-05 07:00'),
    (11, 'Tomas',    'Alvarez',   'tomas.alvarez@transit.example.ca',   '403-555-0111', '2024-08-05 07:10'),
    (12, 'Grace',    'Nguyen',    'grace.nguyen@transit.example.ca',    '403-555-0112', '2025-04-22 07:00'),
    (13, 'Ethan',    'Brooks',    'ethan.brooks@transit.example.ca',    NULL,           '2025-10-06 07:00'),
    (14, 'Fatima',   'Yusuf',     'fatima.yusuf@transit.example.ca',    '403-555-0114', '2026-03-02 07:00'),
    -- Riders (15 to 34)
    (15, 'Emily',    'Carter',    'emily.carter@mail.example.com',      '403-555-0215', '2024-01-14 18:22'),
    (16, 'Jacob',    'Singh',     'jacob.singh@mail.example.com',       NULL,           '2024-03-02 12:05'),
    (17, 'Sofia',    'Hernandez', 'sofia.hernandez@mail.example.com',   '587-555-0217', '2024-06-19 08:40'),
    (18, 'Noah',     'Williams',  'noah.williams@mail.example.com',     '403-555-0218', '2024-09-30 20:11'),
    (19, 'Chloe',    'Martin',    'chloe.martin@mail.example.com',      NULL,           '2025-01-07 07:55'),
    (20, 'Arjun',    'Mehta',     'arjun.mehta@mail.example.com',       '587-555-0220', '2025-02-21 16:30'),
    (21, 'Zainab',   'Ali',       'zainab.ali@mail.example.com',        '403-555-0221', '2025-04-11 09:10'),
    (22, 'Liam',     'O''Brien',  'liam.obrien@mail.example.com',       NULL,           '2025-05-05 22:45'),
    (23, 'Ava',      'Thompson',  'ava.thompson@mail.example.com',      '403-555-0223', '2025-06-28 14:00'),
    (24, 'Wei',      'Zhang',     'wei.zhang@mail.example.com',         '587-555-0224', '2025-08-15 10:20'),
    (25, 'Isabella', 'Rossi',     'isabella.rossi@mail.example.com',    NULL,           '2025-09-09 19:35'),
    (26, 'Mohammed', 'Haddad',    'mohammed.haddad@mail.example.com',   '403-555-0226', '2025-10-23 06:50'),
    (27, 'Ji-woo',   'Park',      'jiwoo.park@mail.example.com',        '587-555-0227', '2025-12-01 11:15'),
    (28, 'Benjamin', 'Lee',       'benjamin.lee@mail.example.com',      NULL,           '2026-01-19 17:05'),
    (29, 'Amara',    'Nwosu',     'amara.nwosu@mail.example.com',       '403-555-0229', '2026-03-08 13:40'),
    (30, 'Henry',    'Wilson',    'henry.wilson@mail.example.com',      '403-555-0230', '2026-04-27 09:00'),
    (31, 'Maya',     'Desai',     'maya.desai@mail.example.com',        NULL,           '2026-06-14 21:25'),
    (32, 'Owen',     'MacDonald', 'owen.macdonald@mail.example.com',    '587-555-0232', '2026-08-03 08:10'),
    (33, 'Leila',    'Farahani',  'leila.farahani@mail.example.com',    '403-555-0233', '2026-10-02 15:45'),
    (34, 'Ryan',     'Cooper',    'ryan.cooper@mail.example.com',       NULL,           '2026-11-10 12:00')
) AS u(id, first_name, last_name, email, phone, registered);

INSERT INTO public.employee (user_id, employee_number)
SELECT user_id, 'EMP-' || (1000 + user_id)
FROM public.app_user
WHERE user_id BETWEEN 1 AND 14;

INSERT INTO public.rider (user_id, display_name)
VALUES (15, 'emilyc'),   (16, 'jsingh'),   (17, 'sofia_h'),  (18, 'noahw'),
       (19, 'chloe.m'),  (20, 'arjun_m'),  (21, 'zainab'),   (22, 'liamob'),
       (23, 'ava_t'),    (24, 'wzhang'),   (25, 'bella'),    (26, 'mhaddad'),
       (27, 'jiwoo'),    (28, 'benlee'),   (29, 'amara'),    (30, 'henryw'),
       (31, 'maya_d'),   (32, 'owenmac'),  (33, 'leila_f'),  (34, 'ryanc');

-- Some riders have multiple accessibility needs listed. Others have none listed.
INSERT INTO public.rider_accessibility_need (rider_id, accessibility_need)
VALUES (15, 'Wheelchair'),
       (17, 'Stroller'),
       (18, 'Visual Impairment'), (18, 'Service Animal'),
       (20, 'Mobility Aid'),
       (21, 'Hearing Impairment'),
       (23, 'Cognitive Support'),
       (24, 'Wheelchair'),        (24, 'Hearing Impairment'),
       (26, 'Mobility Aid'),
       (27, 'Stroller'),
       (29, 'Visual Impairment'),
       (30, 'Mobility Aid'),      (30, 'Hearing Impairment'),
       (32, 'Wheelchair'),
       (33, 'Cognitive Support'), (33, 'Service Animal');

INSERT INTO public.planner (user_id, planning_department)
VALUES (1, 'Network Planning'),
       (2, 'Accessibility Planning'),
       (3, 'Service Planning'),
       (4, 'Long Range Planning');

-- Olivia’s certificate expired on August 31, 2026. File 06 uses it for the expired certificate check.
INSERT INTO public.inspector (user_id, certification_number, certification_expiry)
VALUES (5, 'CERT-AB-2023-0141', '2027-03-31'),
       (6, 'CERT-AB-2022-0087', '2026-12-15'),
       (7, 'CERT-AB-2024-0210', '2028-06-30'),
       (8, 'CERT-AB-2021-0033', '2027-09-30'),
       (9, 'CERT-AB-2020-0012', '2026-08-31');

INSERT INTO public.maintenance_worker (user_id, job_title)
VALUES (10, 'Elevator Technician'),
       (11, 'Electrician'),
       (12, 'Bus Mechanic'),
       (13, 'Shelter Technician'),
       (14, 'Rail Systems Technician');

-- The next account added without an ID will get 35.
SELECT setval(pg_get_serial_sequence('public.app_user', 'user_id'), (SELECT max(user_id) FROM public.app_user));

COMMIT;
