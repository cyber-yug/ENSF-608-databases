-- AI used for repetitive creation of all the tests after the tests were design and samples created.

-- appuser01: valid insert
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, phone, registered_at, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', '403-555-0199', '2026-11-01 09:00', 'x');
ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser02: optional phone empty + registered_at DEFAULT
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9002, 'Luis', 'Perez', 'luis.perez@itpms.test', 'x');

SELECT user_id, phone, registered_at
FROM app_user
WHERE user_id = 9002;

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser03: duplicate primary key
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', 'x');

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Luis', 'Perez', 'luis.perez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser04: first_name NULL
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, NULL, 'Lopez', 'ana.lopez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser05: first_name longer than varchar(50)
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', 'Lopez', 'ana.lopez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser06: last_name NULL
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', NULL, 'ana.lopez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser07: email NULL
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', NULL, 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser08: duplicate email
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', 'x');

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9002, 'Luis', 'Perez', 'ana.lopez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser09: email with an invalid format
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'no-at-sign', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser10: registered_at in the future
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, registered_at, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', '2999-01-01 00:00', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser11: password_hash NULL
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', NULL);

ROLLBACK;
SELECT count(*) FROM app_user;

-- appuser12: user_id given without OVERRIDING SYSTEM VALUE
BEGIN;

INSERT INTO app_user (user_id, first_name, last_name, email, password_hash)
VALUES (9001, 'Ana', 'Lopez', 'ana.lopez@itpms.test', 'x');

ROLLBACK;
SELECT count(*) FROM app_user;

-- employee01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');

-- test
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

ROLLBACK;
SELECT count(*) FROM employee;

-- employee02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001');

ROLLBACK;
SELECT count(*) FROM employee;

-- employee03: Foreign key: app_user 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');

-- test
INSERT INTO employee (user_id, employee_number)
VALUES (999999, 'TEST-E9004');

ROLLBACK;
SELECT count(*) FROM employee;

-- rider01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');

-- test
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

ROLLBACK;
SELECT count(*) FROM rider;

-- rider02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

-- test
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

ROLLBACK;
SELECT count(*) FROM rider;

-- rider03: Foreign key: app_user 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');

-- test
INSERT INTO rider (user_id, display_name)
VALUES (999999, 'Test Rider');

ROLLBACK;
SELECT count(*) FROM rider;

-- rideraccessibilityneed01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

-- test
INSERT INTO rider_accessibility_need (rider_id, accessibility_need)
VALUES (9004, 'Wheelchair');

ROLLBACK;
SELECT count(*) FROM rider_accessibility_need;

-- rideraccessibilityneed02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO rider_accessibility_need (rider_id, accessibility_need)
VALUES (9004, 'Wheelchair');

-- test
INSERT INTO rider_accessibility_need (rider_id, accessibility_need)
VALUES (9004, 'Wheelchair');

ROLLBACK;
SELECT count(*) FROM rider_accessibility_need;

-- rideraccessibilityneed03: Foreign key: rider 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

-- test
INSERT INTO rider_accessibility_need (rider_id, accessibility_need)
VALUES (999999, 'Stroller');

ROLLBACK;
SELECT count(*) FROM rider_accessibility_need;

-- rideraccessibilityneed04: Accessibility need outside the allowed list
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');

-- test
INSERT INTO rider_accessibility_need (rider_id, accessibility_need)
VALUES (9004, 'Jetpack');

ROLLBACK;
SELECT count(*) FROM rider_accessibility_need;

-- planner01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

ROLLBACK;
SELECT count(*) FROM planner;

-- planner02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

-- test
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

ROLLBACK;
SELECT count(*) FROM planner;

-- planner03: Foreign key: employee 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO planner (user_id, planning_department)
VALUES (999999, 'Test Planning');

ROLLBACK;
SELECT count(*) FROM planner;

-- inspector01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);

ROLLBACK;
SELECT count(*) FROM inspector;

-- inspector02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);

-- test
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);

ROLLBACK;
SELECT count(*) FROM inspector;

-- inspector03: Foreign key: employee 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (999999, 'TEST-C9005', current_date + 365);

ROLLBACK;
SELECT count(*) FROM inspector;

-- maintenanceworker01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');

ROLLBACK;
SELECT count(*) FROM maintenance_worker;

-- maintenanceworker02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');

-- test
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');

ROLLBACK;
SELECT count(*) FROM maintenance_worker;

-- maintenanceworker03: Foreign key: employee 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');

-- test
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (999999, 'Test Technician');

ROLLBACK;
SELECT count(*) FROM maintenance_worker;

-- community01: Valid row
BEGIN;

INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

ROLLBACK;
SELECT count(*) FROM community;

-- community02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

-- test
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

ROLLBACK;
SELECT count(*) FROM community;

-- community03: Latitude out of range
BEGIN;

INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test Community', NULL, 91, -114.0719, 1500000.00);

ROLLBACK;
SELECT count(*) FROM community;

-- demographic01: Valid row
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

-- test
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count)
VALUES (9001, '25-44', 'Female', 'Without Disability', 100);

ROLLBACK;
SELECT count(*) FROM demographic;

-- demographic02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count)
VALUES (9001, '25-44', 'Female', 'Without Disability', 100);

-- test
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count)
VALUES (9001, '25-44', 'Female', 'Without Disability', 100);

ROLLBACK;
SELECT count(*) FROM demographic;

-- demographic03: Foreign key: community 999999 does not exist
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

-- test
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count)
VALUES (999999, '65+', 'Male', 'With Disability', 100);

ROLLBACK;
SELECT count(*) FROM demographic;

-- demographic04: Negative population
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);

-- test
INSERT INTO demographic (community_id, age_group, sex, disability_status, population_count)
VALUES (9001, '65+', 'Male', 'With Disability', -1);

ROLLBACK;
SELECT count(*) FROM demographic;

-- transportmode01: Valid row
BEGIN;

INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');

ROLLBACK;
SELECT count(*) FROM transport_mode;

-- transportmode02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');

-- test
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');

ROLLBACK;
SELECT count(*) FROM transport_mode;

-- transportmode03: Capacity class outside Low / High
BEGIN;

INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Ferry', 'Medium');

ROLLBACK;
SELECT count(*) FROM transport_mode;

-- postalarea01: Valid row
BEGIN;

INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

ROLLBACK;
SELECT count(*) FROM postal_area;

-- postalarea02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

-- test
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

ROLLBACK;
SELECT count(*) FROM postal_area;

-- postalarea03: Postal code with a wrong format
BEGIN;

INSERT INTO postal_area (postal_code, city, province)
VALUES ('t9z9z8', 'Calgary', 'AB');

ROLLBACK;
SELECT count(*) FROM postal_area;

-- provider01: Valid row
BEGIN;

-- setup
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

-- test
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

ROLLBACK;
SELECT count(*) FROM provider;

-- provider02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

ROLLBACK;
SELECT count(*) FROM provider;

-- provider03: Foreign key: postal_area 999999 does not exist
BEGIN;

-- setup
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

-- test
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 999999);

ROLLBACK;
SELECT count(*) FROM provider;

-- provider04: Contact e-mail without a valid format
BEGIN;

-- setup
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');

-- test
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test Provider', 'provider-at-itpms', NULL, '1 Test St', 'T9Z 9Z9');

ROLLBACK;
SELECT count(*) FROM provider;


-- route01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM route;

-- route02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

-- test
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM route;

-- route03: Foreign key: transport_mode 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'T901', 'Test Route', 'Active', 999999, 9001);

ROLLBACK;
SELECT count(*) FROM route;

-- route04: Foreign key: provider 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'T901', 'Test Route', 'Active', 9001, 999999);

ROLLBACK;
SELECT count(*) FROM route;

-- route05: Route status outside the allowed list
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'T901', 'Test Route', 'Closed', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM route;

-- stop01: Valid row
BEGIN;

INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

ROLLBACK;
SELECT count(*) FROM stop;

-- stop02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

ROLLBACK;
SELECT count(*) FROM stop;

-- stop03: Stop type outside the allowed list
BEGIN;

INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'TEST-S9101', 'Test Stop', 'Helipad', 51.0450, -114.0700);

ROLLBACK;
SELECT count(*) FROM stop;

-- routeservesstop01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (9001, 1, 9001);

ROLLBACK;
SELECT count(*) FROM route_serves_stop;

-- routeservesstop02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (9001, 1, 9001);

-- test
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (9001, 1, 9001);

ROLLBACK;
SELECT count(*) FROM route_serves_stop;

-- routeservesstop03: Foreign key: route 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (999999, 2, 9001);

ROLLBACK;
SELECT count(*) FROM route_serves_stop;

-- routeservesstop04: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (9001, 2, 999999);

ROLLBACK;
SELECT count(*) FROM route_serves_stop;

-- routeservesstop05: Stop sequence below 1
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO route_serves_stop (route_id, stop_sequence, stop_id)
VALUES (9001, 0, 9001);

ROLLBACK;
SELECT count(*) FROM route_serves_stop;

-- communitystop01: Valid row
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO community_stop (community_id, stop_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM community_stop;

-- communitystop02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO community_stop (community_id, stop_id)
VALUES (9001, 9001);

-- test
INSERT INTO community_stop (community_id, stop_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM community_stop;

-- communitystop03: Foreign key: community 999999 does not exist
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO community_stop (community_id, stop_id)
VALUES (999999, 9001);

ROLLBACK;
SELECT count(*) FROM community_stop;

-- communitystop04: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO community_stop (community_id, stop_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM community_stop;

-- schedule01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

-- test
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);

ROLLBACK;
SELECT count(*) FROM schedule;

-- schedule02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);

-- test
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);

ROLLBACK;
SELECT count(*) FROM schedule;

-- schedule03: Foreign key: route 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

-- test
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 999999);

ROLLBACK;
SELECT count(*) FROM schedule;

-- schedule04: Schedule ends before it starts
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);

-- test
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Weekday', 15, '06:00', '22:00', '2026-01-01', '2025-12-31', 9001);

ROLLBACK;
SELECT count(*) FROM schedule;

-- vehicle01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle;

-- vehicle02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle;

-- vehicle03: Foreign key: provider 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'TEST-V9101', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 999999, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle;

-- vehicle04: Foreign key: transport_mode 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'TEST-V9101', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 999999);

ROLLBACK;
SELECT count(*) FROM vehicle;

-- vehicle05: Negative seating capacity
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');

-- test
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'TEST-V9101', 2020, 'Diesel', 'In Service', 'Standard Bus', -1, 30, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle;

-- trip01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM trip;

-- trip02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM trip;

-- trip03: Foreign key: schedule 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 999999, 9001);

ROLLBACK;
SELECT count(*) FROM trip;

-- trip04: Foreign key: vehicle 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 999999);

ROLLBACK;
SELECT count(*) FROM trip;

-- trip05: Status 'Scheduled' with actual times filled
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-02', 'Scheduled', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM trip;

-- featuretype01: Valid row
BEGIN;

INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

ROLLBACK;
SELECT count(*) FROM feature_type;

-- featuretype02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH');

ROLLBACK;
SELECT count(*) FROM feature_type;

-- featuretype03: Category outside the allowed list
BEGIN;

INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test Item 9101', 'Luxury', 'BOTH');

ROLLBACK;
SELECT count(*) FROM feature_type;

-- vehiclefeature01: Valid row
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO vehicle_feature (vehicle_id, feature_type_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle_feature;

-- vehiclefeature02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO vehicle_feature (vehicle_id, feature_type_id)
VALUES (9001, 9001);

-- test
INSERT INTO vehicle_feature (vehicle_id, feature_type_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM vehicle_feature;

-- vehiclefeature03: Foreign key: vehicle 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO vehicle_feature (vehicle_id, feature_type_id)
VALUES (999999, 9002);

ROLLBACK;
SELECT count(*) FROM vehicle_feature;

-- vehiclefeature04: Foreign key: feature_type 999999 does not exist
BEGIN;

-- setup
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO vehicle_feature (vehicle_id, feature_type_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM vehicle_feature;

-- stopfeature01: Valid row
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (9001, 9001, 1, 'Good', '2026-11-01 10:00');

ROLLBACK;
SELECT count(*) FROM stop_feature;

-- stopfeature02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (9001, 9001, 1, 'Good', '2026-11-01 10:00');

-- test
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (9001, 9001, 1, 'Good', '2026-11-01 10:00');

ROLLBACK;
SELECT count(*) FROM stop_feature;

-- stopfeature03: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (999999, 9002, 1, 'Good', '2026-11-01 10:00');

ROLLBACK;
SELECT count(*) FROM stop_feature;

-- stopfeature04: Foreign key: feature_type 999999 does not exist
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (9001, 999999, 1, 'Good', '2026-11-01 10:00');

ROLLBACK;
SELECT count(*) FROM stop_feature;

-- stopfeature05: Quantity below 1
BEGIN;

-- setup
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');

-- test
INSERT INTO stop_feature (stop_id, feature_type_id, quantity, feature_condition, last_updated)
VALUES (9001, 9002, 0, 'Good', '2026-11-01 10:00');

ROLLBACK;
SELECT count(*) FROM stop_feature;

-- incidentreport01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport03: Foreign key: rider 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 999999, 9001, NULL, NULL);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport04: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 999999, NULL, NULL);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport05: Foreign key: trip 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, 999999, NULL);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport06: Foreign key: route 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, 999999);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- incidentreport07: Incident with both a trip and a route
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);

-- test
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, 9001, 9001);

ROLLBACK;
SELECT count(*) FROM incident_report;

-- inspection01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

ROLLBACK;
SELECT count(*) FROM inspection;

-- inspection02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

ROLLBACK;
SELECT count(*) FROM inspection;

-- inspection03: Foreign key: inspector 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 10:00', 'Incident Response', 'Fair', 999999, 9001);

ROLLBACK;
SELECT count(*) FROM inspection;

-- inspection04: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 999999);

ROLLBACK;
SELECT count(*) FROM inspection;

-- inspection05: Inspection type outside the allowed list
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);

-- test
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 10:00', 'Random', 'Fair', 9002, 9001);

ROLLBACK;
SELECT count(*) FROM inspection;

-- inspectionincident01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection_incident (inspection_id, incident_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_incident;

-- inspectionincident02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO inspection_incident (inspection_id, incident_id)
VALUES (9001, 9001);

-- test
INSERT INTO inspection_incident (inspection_id, incident_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_incident;

-- inspectionincident03: Foreign key: inspection 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection_incident (inspection_id, incident_id)
VALUES (999999, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_incident;

-- inspectionincident04: Foreign key: incident_report 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO rider (user_id, display_name)
VALUES (9004, 'Test Rider');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO schedule (schedule_id, day_type, frequency, start_time, end_time, effective_start, effective_end, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Weekday', 15, '06:00', '22:00', '2026-01-01', NULL, 9001);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO trip (trip_id, service_date, trip_status, scheduled_departure, scheduled_arrival, actual_departure, actual_arrival, passenger_count, schedule_id, vehicle_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-02', 'Completed', '2026-11-02 08:00', '2026-11-02 08:45', '2026-11-02 08:02', '2026-11-02 08:50', 35, 9001, 9001);
INSERT INTO incident_report (incident_id, incident_category, reported_at, description, report_status, rider_id, stop_id, trip_id, route_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Accessibility', '2026-11-02 09:00', 'Test: ramp blocked', 'Submitted', 9004, 9001, NULL, NULL);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection_incident (inspection_id, incident_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM inspection_incident;

-- inspectionnote01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection_note (inspection_id, note)
VALUES (9001, 'Test note');

ROLLBACK;
SELECT count(*) FROM inspection_note;

-- inspectionnote02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO inspection_note (inspection_id, note)
VALUES (9001, 'Test note');

-- test
INSERT INTO inspection_note (inspection_id, note)
VALUES (9001, 'Test note');

ROLLBACK;
SELECT count(*) FROM inspection_note;

-- inspectionnote03: Foreign key: inspection 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);

-- test
INSERT INTO inspection_note (inspection_id, note)
VALUES (999999, 'Test note 2');

ROLLBACK;
SELECT count(*) FROM inspection_note;

-- maintenanceorder01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- maintenanceorder02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- maintenanceorder03: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 999999, NULL, 9003);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- maintenanceorder04: Foreign key: vehicle 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, NULL, 999999, 9003);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- maintenanceorder05: Foreign key: maintenance_worker 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 999999);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- maintenanceorder06: Order for a stop AND a vehicle
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);

-- test
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, 9001, 9003);

ROLLBACK;
SELECT count(*) FROM maintenance_order;

-- inspectionfinding01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 1, 'Test: ramp damaged', 'High', 'Open', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- inspectionfinding02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 1, 'Test: ramp damaged', 'High', 'Open', 9001, 9001);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 1, 'Test: ramp damaged', 'High', 'Open', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- inspectionfinding03: Foreign key: inspection 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (999999, 2, 'Test: ramp damaged', 'High', 'Open', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- inspectionfinding04: Foreign key: feature_type 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 2, 'Test: ramp damaged', 'High', 'Open', 999999, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- inspectionfinding05: Foreign key: maintenance_order 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 2, 'Test: ramp damaged', 'High', 'Open', 9001, 999999);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- inspectionfinding06: Severity outside the allowed list
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO inspector (user_id, certification_number, certification_expiry)
VALUES (9002, 'TEST-C9002', current_date + 365);
INSERT INTO maintenance_worker (user_id, job_title)
VALUES (9003, 'Test Technician');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO vehicle (vehicle_id, fleet_number, model_year, fuel_type, vehicle_status, vehicle_type, seating_capacity, standing_capacity, provider_id, mode_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-V9001', 2020, 'Diesel', 'In Service', 'Standard Bus', 40, 30, 9001, 9001);
INSERT INTO feature_type (feature_type_id, feature_name, category, applies_to)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Ramp', 'Accessibility', 'BOTH'),
       (9002, 'Test Bench', 'Comfort', 'STOP');
INSERT INTO inspection (inspection_id, inspection_date, inspection_type, overall_condition, inspector_id, stop_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 10:00', 'Incident Response', 'Fair', 9002, 9001);
INSERT INTO maintenance_order (order_id, order_date, description, priority, order_status, date_completed, stop_id, vehicle_id, maintenance_worker_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-03 12:00', 'Test: repair ramp', 'High', 'Open', NULL, 9001, NULL, 9003);

-- test
INSERT INTO inspection_finding (inspection_id, finding_number, description, severity, finding_status, feature_type_id, order_id)
VALUES (9001, 2, 'Test: ramp damaged', 'Extreme', 'Open', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM inspection_finding;

-- planningproposal01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

-- test
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

ROLLBACK;
SELECT count(*) FROM planning_proposal;

-- planningproposal02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

ROLLBACK;
SELECT count(*) FROM planning_proposal;

-- planningproposal03: Foreign key: planner 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

-- test
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 999999);

ROLLBACK;
SELECT count(*) FROM planning_proposal;

-- planningproposal04: Proposal status outside the allowed list
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');

-- test
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Archived', 9001);

ROLLBACK;
SELECT count(*) FROM planning_proposal;

-- evaluation01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM evaluation;

-- evaluation02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);

-- test
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM evaluation;

-- evaluation03: Foreign key: planning_proposal 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-05', 75.00, 50000.00, 'Recommended', 999999, 9001);

ROLLBACK;
SELECT count(*) FROM evaluation;

-- evaluation04: Foreign key: planner 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 999999);

ROLLBACK;
SELECT count(*) FROM evaluation;

-- evaluation05: Accessibility score above 100
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9101, '2026-11-05', 101, 50000.00, 'Recommended', 9001, 9001);

ROLLBACK;
SELECT count(*) FROM evaluation;

-- evaluationcomment01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);

-- test
INSERT INTO evaluation_comment (evaluation_id, comment_text)
VALUES (9001, 'Test comment');

ROLLBACK;
SELECT count(*) FROM evaluation_comment;

-- evaluationcomment02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);
INSERT INTO evaluation_comment (evaluation_id, comment_text)
VALUES (9001, 'Test comment');

-- test
INSERT INTO evaluation_comment (evaluation_id, comment_text)
VALUES (9001, 'Test comment');

ROLLBACK;
SELECT count(*) FROM evaluation_comment;

-- evaluationcomment03: Foreign key: evaluation 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO evaluation (evaluation_id, evaluation_date, accessibility_score, estimated_cost, evaluation_result, proposal_id, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, '2026-11-05', 75.00, 50000.00, 'Recommended', 9001, 9001);

-- test
INSERT INTO evaluation_comment (evaluation_id, comment_text)
VALUES (999999, 'Test comment 2');

ROLLBACK;
SELECT count(*) FROM evaluation_comment;

-- proposalcommunity01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_community (proposal_id, community_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_community;

-- proposalcommunity02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO proposal_community (proposal_id, community_id)
VALUES (9001, 9001);

-- test
INSERT INTO proposal_community (proposal_id, community_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_community;

-- proposalcommunity03: Foreign key: planning_proposal 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_community (proposal_id, community_id)
VALUES (999999, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_community;

-- proposalcommunity04: Foreign key: community 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO community (community_id, community_name, description, latitude, longitude, area_m2)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Community', NULL, 51.0447, -114.0719, 1500000.00);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_community (proposal_id, community_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM proposal_community;

-- proposalroute01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_route (proposal_id, route_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_route;

-- proposalroute02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO proposal_route (proposal_id, route_id)
VALUES (9001, 9001);

-- test
INSERT INTO proposal_route (proposal_id, route_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_route;

-- proposalroute03: Foreign key: planning_proposal 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_route (proposal_id, route_id)
VALUES (999999, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_route;

-- proposalroute04: Foreign key: route 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO transport_mode (mode_id, mode_name, capacity_class)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Ferry', 'High');
INSERT INTO postal_area (postal_code, city, province)
VALUES ('T9Z 9Z9', 'Calgary', 'AB');
INSERT INTO provider (provider_id, provider_name, contact_email, contact_phone, street, postal_code)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test Provider', 'provider@itpms.test', NULL, '1 Test St', 'T9Z 9Z9');
INSERT INTO route (route_id, route_number, route_name, route_status, mode_id, provider_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'T901', 'Test Route', 'Active', 9001, 9001);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_route (proposal_id, route_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM proposal_route;

-- proposalstop01: Valid row
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_stop (proposal_id, stop_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_stop;

-- proposalstop02: Duplicate primary key
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);
INSERT INTO proposal_stop (proposal_id, stop_id)
VALUES (9001, 9001);

-- test
INSERT INTO proposal_stop (proposal_id, stop_id)
VALUES (9001, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_stop;

-- proposalstop03: Foreign key: planning_proposal 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_stop (proposal_id, stop_id)
VALUES (999999, 9001);

ROLLBACK;
SELECT count(*) FROM proposal_stop;

-- proposalstop04: Foreign key: stop 999999 does not exist
BEGIN;

-- setup
INSERT INTO app_user (user_id, first_name, last_name, email, phone, password_hash)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test', 'Planner', 'test9001@itpms.test', NULL, 'x'),
       (9002, 'Test', 'Inspector', 'test9002@itpms.test', NULL, 'x'),
       (9003, 'Test', 'Worker', 'test9003@itpms.test', NULL, 'x'),
       (9004, 'Test', 'Rider', 'test9004@itpms.test', NULL, 'x'),
       (9005, 'Test', 'Spare', 'test9005@itpms.test', NULL, 'x');
INSERT INTO employee (user_id, employee_number)
VALUES (9001, 'TEST-E9001'),
       (9002, 'TEST-E9002'),
       (9003, 'TEST-E9003'),
       (9005, 'TEST-E9005');
INSERT INTO planner (user_id, planning_department)
VALUES (9001, 'Test Planning');
INSERT INTO stop (stop_id, stop_code, stop_name, stop_type, latitude, longitude)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'TEST-S9001', 'Test Stop', 'Bus Stop', 51.0450, -114.0700);
INSERT INTO planning_proposal (proposal_id, title, description, proposal_type, proposed_date, proposal_status, planner_id)
OVERRIDING SYSTEM VALUE
VALUES (9001, 'Test proposal', 'Test description', 'New Stop', '2026-11-01', 'Submitted', 9001);

-- test
INSERT INTO proposal_stop (proposal_id, stop_id)
VALUES (9001, 999999);

ROLLBACK;
SELECT count(*) FROM proposal_stop;