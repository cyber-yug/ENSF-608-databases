/* =====================================================================
   Database  : neondb (PostgreSQL 18 or later)
   Author    : ENSF 608 Group 12
   Created   : 2026-11-10
   Depends on: empty database created by 00_create_database.sql (this is not applied to the cloud server)
   Rollback  : none (baseline). To start over: DROP DATABASE neondb;

   Naming
     Identifiers are lower_snake_case. PostgreSQL folds unquoted names to
     lower case anyway (APP_USER and app_user are the same table), so never
     wrap them in double quotes. Tables live in schema "public", PostgreSQL's
     equivalent of SQL Server's "dbo".

	Notes from Ying:
	PostgreSQL string comparisons are case-sensitive!
   ===================================================================== */
ROLLBACK;

BEGIN;

/* ---------------------------------------------------------------------
   0. Guards
   --------------------------------------------------------------------- */
DO $$
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NOT NULL THEN
        RAISE EXCEPTION 'Already baselined: meta.schema_history exists.';
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.tables
               WHERE table_schema = 'public' AND table_type = 'BASE TABLE' AND table_name NOT IN (
          'spatial_ref_sys',
          'schema_migrations'
      	 )   -- Actually, I feel having the history table in a seperate folder is better. Anyway, I leave the Guatam's design untouched, just added my stuff. 
	  ) THEN
        RAISE EXCEPTION 'Schema public already contains tables; the baseline needs an empty database.';
    END IF;
    IF current_setting('server_version_num')::int < 180000 THEN
        RAISE EXCEPTION 'PostgreSQL 18 or later is required (virtual generated column); this server is %.',
                        current_setting('server_version');
    END IF;
END $$;

/* ---------------------------------------------------------------------
   1. Schema version history (SQL Server V002)
   --------------------------------------------------------------------- */
CREATE SCHEMA meta;

CREATE TABLE meta.schema_history (
    installed_rank    int GENERATED ALWAYS AS IDENTITY,
    version           int           NOT NULL,
    description       varchar(200)  NOT NULL,
    type              varchar(10)   NOT NULL,
    script            varchar(200)  NOT NULL,
    notes             varchar(1000) NULL,
    installed_by      varchar(128)  NOT NULL DEFAULT current_user,
    installed_on      timestamp(0)  NOT NULL DEFAULT localtimestamp(0),
    execution_time_ms int           NOT NULL,
    success           boolean       NOT NULL,
    CONSTRAINT pk_schema_history PRIMARY KEY (installed_rank),
    CONSTRAINT ck_schema_history_type CHECK (type IN ('BASELINE', 'SQL', 'UNDO'))
);
COMMENT ON TABLE meta.schema_history IS
    'Append-only log of schema migrations (modelled on Flyway''s flyway_schema_history). Not part of the neondb data model.';

/* =====================================================================
   2. Users and specialization
   ===================================================================== */
CREATE TABLE app_user (
    user_id         int GENERATED ALWAYS AS IDENTITY,
    first_name      varchar(50)  NOT NULL,
    last_name       varchar(50)  NOT NULL,
    email           varchar(100) NOT NULL,
    phone           varchar(20)  NULL,
    registered_at   timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    password_hash   varchar(255) NOT NULL,
    CONSTRAINT pk_app_user PRIMARY KEY (user_id),
    CONSTRAINT uq_app_user_email UNIQUE (email),
    CONSTRAINT ck_app_user_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT ck_app_user_registered_not_future CHECK (registered_at <= localtimestamp(0))      -- V004
);

-- Subtype of APP_USER
CREATE TABLE employee (
    user_id         int          NOT NULL,
    employee_number varchar(30)  NOT NULL,
    CONSTRAINT pk_employee PRIMARY KEY (user_id),
    CONSTRAINT uq_employee_employee_number UNIQUE (employee_number),
    CONSTRAINT fk_employee_app_user FOREIGN KEY (user_id)
        REFERENCES app_user (user_id) ON DELETE CASCADE
);

-- Subtype of APP_USER
CREATE TABLE rider (
    user_id         int          NOT NULL,
    display_name    varchar(100) NULL,
    CONSTRAINT pk_rider PRIMARY KEY (user_id),
    CONSTRAINT fk_rider_app_user FOREIGN KEY (user_id)
        REFERENCES app_user (user_id) ON DELETE CASCADE
);

-- Multivalued attribute of RIDER
CREATE TABLE rider_accessibility_need (
    rider_id           int          NOT NULL,
    accessibility_need varchar(100) NOT NULL,
    CONSTRAINT pk_rider_accessibility_need PRIMARY KEY (rider_id, accessibility_need),
    CONSTRAINT fk_rider_accessibility_need_rider FOREIGN KEY (rider_id)
        REFERENCES rider (user_id) ON DELETE CASCADE,
    CONSTRAINT ck_rider_accessibility_need_need CHECK (accessibility_need IN
        ('Wheelchair', 'Mobility Aid', 'Visual Impairment', 'Hearing Impairment',
         'Cognitive Support', 'Service Animal', 'Stroller'))
);

-- Subtype of EMPLOYEE
CREATE TABLE planner (
    user_id             int          NOT NULL,
    planning_department varchar(100) NOT NULL,
    CONSTRAINT pk_planner PRIMARY KEY (user_id),
    CONSTRAINT fk_planner_employee FOREIGN KEY (user_id)
        REFERENCES employee (user_id) ON DELETE CASCADE
);

-- Subtype of EMPLOYEE
CREATE TABLE inspector (
    user_id              int         NOT NULL,
    certification_number varchar(50) NOT NULL,
    certification_expiry date        NOT NULL,
    CONSTRAINT pk_inspector PRIMARY KEY (user_id),
    CONSTRAINT uq_inspector_certification_number UNIQUE (certification_number),
    CONSTRAINT fk_inspector_employee FOREIGN KEY (user_id)
        REFERENCES employee (user_id) ON DELETE CASCADE
);

-- Subtype of EMPLOYEE
CREATE TABLE maintenance_worker (
    user_id         int          NOT NULL,
    job_title       varchar(100) NOT NULL,
    CONSTRAINT pk_maintenance_worker PRIMARY KEY (user_id),
    CONSTRAINT fk_maintenance_worker_employee FOREIGN KEY (user_id)
        REFERENCES employee (user_id) ON DELETE CASCADE
);

/* =====================================================================
   3. Community and population
   ===================================================================== */
CREATE TABLE community (
    community_id    int GENERATED ALWAYS AS IDENTITY,
    community_name  varchar(100)  NOT NULL,
    description     varchar(255)  NULL,
    area            numeric(12,2) NULL,
    latitude        numeric(10,7) NOT NULL,
    longitude       numeric(10,7) NOT NULL,
    CONSTRAINT pk_community PRIMARY KEY (community_id),
    CONSTRAINT ck_community_area CHECK (area IS NULL OR area > 0),
    CONSTRAINT ck_community_latitude CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT ck_community_longitude CHECK (longitude BETWEEN -180 AND 180)
);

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

/* =====================================================================
   4. Transit network
   ===================================================================== */
CREATE TABLE transport_mode (
    mode_id         int GENERATED ALWAYS AS IDENTITY,
    mode_name       varchar(50) NOT NULL,
    capacity_class  varchar(30) NOT NULL,
    CONSTRAINT pk_transport_mode PRIMARY KEY (mode_id),
    CONSTRAINT uq_transport_mode_mode_name UNIQUE (mode_name),
    CONSTRAINT ck_transport_mode_mode_name CHECK (mode_name IN
        ('Local Bus', 'Bus Rapid Transit (BRT)', 'Light Rail Transit (LRT)',
         'Metro/Subway', 'Commuter Rail', 'Ferry')),
    CONSTRAINT ck_transport_mode_capacity_class CHECK (capacity_class IN ('Low', 'High'))
);

-- Normalization D5: postal_code -> city, province
CREATE TABLE postal_area (
    postal_code     varchar(15) NOT NULL,
    city            varchar(50) NOT NULL,
    province        varchar(50) NOT NULL,
    CONSTRAINT pk_postal_area PRIMARY KEY (postal_code),
    -- Canadian format A1A 1A1; the regex operator ~ is case-sensitive, so letters must be upper case
    CONSTRAINT ck_postal_area_postal_code CHECK (postal_code ~ '^[A-Z][0-9][A-Z] [0-9][A-Z][0-9]$'),
    CONSTRAINT ck_postal_area_province CHECK (province IN
        ('AB', 'BC', 'MB', 'NB', 'NL', 'NS', 'NT', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT'))
);

CREATE TABLE provider (
    provider_id     int GENERATED ALWAYS AS IDENTITY,
    provider_name   varchar(100) NOT NULL,
    contact_email   varchar(100) NULL,
    contact_phone   varchar(20)  NULL,
    street          varchar(100) NULL,
    postal_code     varchar(15)  NULL,
    CONSTRAINT pk_provider PRIMARY KEY (provider_id),
    CONSTRAINT fk_provider_postal_area FOREIGN KEY (postal_code)
        REFERENCES postal_area (postal_code),
    CONSTRAINT ck_provider_contact_email CHECK (contact_email IS NULL OR contact_email LIKE '%_@_%._%')
);

CREATE TABLE route (
    route_id        int GENERATED ALWAYS AS IDENTITY,
    route_number    varchar(20)  NOT NULL,
    route_name      varchar(100) NOT NULL,
    route_status    varchar(30)  NOT NULL,
    mode_id         int          NOT NULL,
    provider_id     int          NOT NULL,
    CONSTRAINT pk_route PRIMARY KEY (route_id),
    CONSTRAINT fk_route_transport_mode FOREIGN KEY (mode_id)
        REFERENCES transport_mode (mode_id),
    CONSTRAINT fk_route_provider FOREIGN KEY (provider_id)
        REFERENCES provider (provider_id),
    CONSTRAINT ck_route_route_status CHECK (route_status IN ('Planned', 'Active', 'Suspended', 'Discontinued'))
);

CREATE TABLE stop (
    stop_id         int GENERATED ALWAYS AS IDENTITY,
    stop_code       varchar(30)   NOT NULL,
    stop_name       varchar(100)  NOT NULL,
    stop_type       varchar(30)   NULL,
    latitude        numeric(10,7) NOT NULL,
    longitude       numeric(10,7) NOT NULL,
    CONSTRAINT pk_stop PRIMARY KEY (stop_id),
    CONSTRAINT uq_stop_stop_code UNIQUE (stop_code),
    CONSTRAINT ck_stop_stop_type CHECK (stop_type IN
        ('Bus Stop', 'BRT Station', 'LRT Station', 'Subway Station',
         'Rail Station', 'Ferry Terminal', 'Transit Terminal')),
    CONSTRAINT ck_stop_latitude CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT ck_stop_longitude CHECK (longitude BETWEEN -180 AND 180)
);

-- Ordered stops of a route (M:N ROUTE-STOP with sequence)
CREATE TABLE route_serves_stop (
    route_id        int NOT NULL,
    stop_sequence   int NOT NULL,
    stop_id         int NOT NULL,
    CONSTRAINT pk_route_serves_stop PRIMARY KEY (route_id, stop_sequence),
    CONSTRAINT fk_route_serves_stop_route FOREIGN KEY (route_id)
        REFERENCES route (route_id) ON DELETE CASCADE,
    CONSTRAINT fk_route_serves_stop_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT ck_route_serves_stop_sequence CHECK (stop_sequence >= 1)
);

-- M:N COMMUNITY-STOP
CREATE TABLE community_route_stop (
    community_id    int NOT NULL,
    stop_id         int NOT NULL,
    CONSTRAINT pk_community_route_stop PRIMARY KEY (community_id, stop_id),
    CONSTRAINT fk_community_route_stop_community FOREIGN KEY (community_id)
        REFERENCES community (community_id) ON DELETE CASCADE,
    CONSTRAINT fk_community_route_stop_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id) ON DELETE CASCADE
);

/* =====================================================================
   5. Schedules, vehicles and trips
   ===================================================================== */
CREATE TABLE schedule (
    schedule_id     int GENERATED ALWAYS AS IDENTITY,
    day_type        varchar(30) NOT NULL,
    frequency       int         NOT NULL,
    start_time      time(0)     NOT NULL,
    end_time        time(0)     NOT NULL,
    effective_start date        NOT NULL,
    effective_end   date        NULL,          -- NULL = open-ended
    route_id        int         NOT NULL,
    CONSTRAINT pk_schedule PRIMARY KEY (schedule_id),
    CONSTRAINT fk_schedule_route FOREIGN KEY (route_id)
        REFERENCES route (route_id),
    CONSTRAINT ck_schedule_day_type CHECK (day_type IN ('Weekday', 'Saturday', 'Sunday', 'Holiday')),
    CONSTRAINT ck_schedule_frequency CHECK (frequency > 0),
    CONSTRAINT ck_schedule_effective CHECK (effective_end IS NULL OR effective_end >= effective_start)
);

CREATE TABLE vehicle (
    vehicle_id        int GENERATED ALWAYS AS IDENTITY,
    fleet_number      varchar(30) NOT NULL,
    model_year        int         NULL,
    fuel_type         varchar(30) NULL,
    vehicle_status    varchar(30) NOT NULL,
    vehicle_type      varchar(50) NOT NULL,
    seating_capacity  int         NOT NULL,
    standing_capacity int         NOT NULL,
    provider_id       int         NOT NULL,
    mode_id           int         NOT NULL,
    CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
    CONSTRAINT uq_vehicle_fleet_number UNIQUE (fleet_number),
    CONSTRAINT fk_vehicle_provider FOREIGN KEY (provider_id)
        REFERENCES provider (provider_id),
    CONSTRAINT fk_vehicle_transport_mode FOREIGN KEY (mode_id)
        REFERENCES transport_mode (mode_id),
    CONSTRAINT ck_vehicle_fuel_type CHECK (fuel_type IN ('Diesel', 'Hybrid', 'Electric', 'CNG', 'Gasoline')),
    CONSTRAINT ck_vehicle_vehicle_status CHECK (vehicle_status IN
        ('In Service', 'Out of Service', 'Under Maintenance', 'Retired')),
    CONSTRAINT ck_vehicle_vehicle_type CHECK (vehicle_type IN
        ('Minibus', 'Standard Bus', 'Articulated Bus', 'Light Rail Vehicle',
         'Subway Car', 'Commuter Rail Car', 'Ferry')),
    CONSTRAINT ck_vehicle_model_year CHECK (model_year IS NULL OR model_year BETWEEN 1950 AND 2100),
    CONSTRAINT ck_vehicle_capacity CHECK (seating_capacity >= 0 AND standing_capacity >= 0)
);

CREATE TABLE trip (
    trip_id             int GENERATED ALWAYS AS IDENTITY,
    service_date        date         NOT NULL,
    trip_status         varchar(30)  NOT NULL,
    scheduled_departure timestamp(0) NOT NULL,
    scheduled_arrival   timestamp(0) NOT NULL,
    actual_departure    timestamp(0) NULL,
    actual_arrival      timestamp(0) NULL,
    passenger_count     int          NULL,
    schedule_id         int          NOT NULL,
    vehicle_id          int          NULL,      -- NULL only while Scheduled or if Cancelled
    CONSTRAINT pk_trip PRIMARY KEY (trip_id),
    CONSTRAINT fk_trip_schedule FOREIGN KEY (schedule_id)
        REFERENCES schedule (schedule_id),
    CONSTRAINT fk_trip_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id),
    CONSTRAINT ck_trip_trip_status CHECK (trip_status IN ('Scheduled', 'In Progress', 'Completed', 'Cancelled')),
    -- a trip that has run (or is running) must have a vehicle
    CONSTRAINT ck_trip_vehicle_assigned CHECK (vehicle_id IS NOT NULL
                                               OR trip_status IN ('Scheduled', 'Cancelled')),
    -- actual times must match the trip's progress
    CONSTRAINT ck_trip_actuals_by_status CHECK (
        (trip_status = 'Scheduled'   AND actual_departure IS NULL     AND actual_arrival IS NULL) OR
        (trip_status = 'In Progress' AND actual_departure IS NOT NULL AND actual_arrival IS NULL) OR
        (trip_status = 'Completed'   AND actual_departure IS NOT NULL AND actual_arrival IS NOT NULL) OR
        (trip_status = 'Cancelled'   AND actual_arrival IS NULL)),
    -- V004: actual times are recorded after they happen
    CONSTRAINT ck_trip_actuals_not_future CHECK (
        (actual_departure IS NULL OR actual_departure <= localtimestamp(0)) AND
        (actual_arrival   IS NULL OR actual_arrival   <= localtimestamp(0))),
    CONSTRAINT ck_trip_scheduled CHECK (scheduled_arrival > scheduled_departure),
    CONSTRAINT ck_trip_actual CHECK (actual_arrival IS NULL OR actual_departure IS NULL
                                     OR actual_arrival >= actual_departure),
    CONSTRAINT ck_trip_passenger_count CHECK (passenger_count IS NULL OR passenger_count >= 0)
);

/* =====================================================================
   6. Features (normalization D1)
   ===================================================================== */
-- One catalog shared by stops, vehicles and findings
CREATE TABLE feature_type (
    feature_type_id  int GENERATED ALWAYS AS IDENTITY,
    feature_name     varchar(100) NOT NULL,
    category         varchar(50)  NOT NULL,
    applies_to       varchar(10)  NOT NULL,
    -- V006: derived attribute, calculated on read and never stored (like a non-persisted computed column)
    is_accessibility boolean GENERATED ALWAYS AS (category = 'Accessibility') VIRTUAL,
    CONSTRAINT pk_feature_type PRIMARY KEY (feature_type_id),
    CONSTRAINT uq_feature_type_feature_name UNIQUE (feature_name),
    CONSTRAINT ck_feature_type_category CHECK (category IN ('Accessibility', 'Comfort', 'Safety', 'Information')),
    CONSTRAINT ck_feature_type_applies_to CHECK (applies_to IN ('STOP', 'VEHICLE', 'BOTH'))
);
COMMENT ON COLUMN feature_type.is_accessibility IS
    'Derived (V006): true exactly when category = ''Accessibility''. Read-only; set category instead.';

-- Replaces the logical model's VEHICLE_ACCESSIBILITY_FEATURE (D1)
CREATE TABLE vehicle_feature (
    vehicle_id       int NOT NULL,
    feature_type_id  int NOT NULL,
    CONSTRAINT pk_vehicle_feature PRIMARY KEY (vehicle_id, feature_type_id),
    CONSTRAINT fk_vehicle_feature_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id) ON DELETE CASCADE,
    CONSTRAINT fk_vehicle_feature_feature_type FOREIGN KEY (feature_type_id)
        REFERENCES feature_type (feature_type_id)
);

-- D1: PK (stop_id, feature_type_id), M:N with attributes
CREATE TABLE stop_feature (
    stop_id           int          NOT NULL,
    feature_type_id   int          NOT NULL,
    quantity          int          NOT NULL DEFAULT 1,
    feature_condition varchar(30)  NULL,
    last_updated      timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    CONSTRAINT pk_stop_feature PRIMARY KEY (stop_id, feature_type_id),
    CONSTRAINT fk_stop_feature_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id) ON DELETE CASCADE,
    CONSTRAINT fk_stop_feature_feature_type FOREIGN KEY (feature_type_id)
        REFERENCES feature_type (feature_type_id),
    CONSTRAINT ck_stop_feature_quantity CHECK (quantity >= 1),
    CONSTRAINT ck_stop_feature_condition CHECK (feature_condition IN ('Good', 'Fair', 'Poor', 'Critical'))
);

/* =====================================================================
   7. Incidents, inspections and maintenance (D2, D3, D4)
   ===================================================================== */
-- D3: route_id only when there is no trip
CREATE TABLE incident_report (
    incident_id       int GENERATED ALWAYS AS IDENTITY,
    incident_category varchar(50)  NOT NULL,
    reported_at       timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    description       varchar(500) NOT NULL,
    report_status     varchar(30)  NOT NULL,
    rider_id          int          NOT NULL,
    stop_id           int          NULL,
    trip_id           int          NULL,
    route_id          int          NULL,
    CONSTRAINT pk_incident_report PRIMARY KEY (incident_id),
    CONSTRAINT fk_incident_report_rider FOREIGN KEY (rider_id)
        REFERENCES rider (user_id),
    CONSTRAINT fk_incident_report_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT fk_incident_report_trip FOREIGN KEY (trip_id)
        REFERENCES trip (trip_id),
    CONSTRAINT fk_incident_report_route FOREIGN KEY (route_id)
        REFERENCES route (route_id),
    CONSTRAINT ck_incident_report_category CHECK (incident_category IN
        ('Safety', 'Accessibility', 'Damage', 'Cleanliness', 'Delay', 'Crowding', 'Other')),
    CONSTRAINT ck_incident_report_status CHECK (report_status IN
        ('Submitted', 'Under Review', 'Resolved', 'Rejected')),
    CONSTRAINT ck_incident_report_reported_not_future CHECK (reported_at <= localtimestamp(0)),   -- V004
    -- D3: a trip already determines its route (trip -> schedule -> route)
    CONSTRAINT ck_incident_report_trip_or_route CHECK (trip_id IS NULL OR route_id IS NULL),
    -- R5: an incident must be about a stop, a trip or a route
    CONSTRAINT ck_incident_report_has_location CHECK (stop_id IS NOT NULL OR trip_id IS NOT NULL
                                                      OR route_id IS NOT NULL)
);

-- V005: no incident column; links to incidents live in inspection_incident
CREATE TABLE inspection (
    inspection_id     int GENERATED ALWAYS AS IDENTITY,
    inspection_date   timestamp(0) NOT NULL,
    inspection_type   varchar(50)  NOT NULL,
    overall_condition varchar(50)  NULL,
    inspector_id      int          NOT NULL,
    stop_id           int          NOT NULL,
    CONSTRAINT pk_inspection PRIMARY KEY (inspection_id),
    CONSTRAINT fk_inspection_inspector FOREIGN KEY (inspector_id)
        REFERENCES inspector (user_id),
    CONSTRAINT fk_inspection_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT ck_inspection_type CHECK (inspection_type IN
        ('Routine', 'Incident Response', 'Follow-up', 'Accessibility Audit')),
    CONSTRAINT ck_inspection_overall_condition CHECK (overall_condition IN ('Good', 'Fair', 'Poor', 'Critical'))
);

-- V005: incident reports and inspections are many-to-many; no row = routine inspection
CREATE TABLE inspection_incident (
    inspection_id int NOT NULL,
    incident_id   int NOT NULL,
    CONSTRAINT pk_inspection_incident PRIMARY KEY (inspection_id, incident_id),
    CONSTRAINT fk_inspection_incident_inspection FOREIGN KEY (inspection_id)
        REFERENCES inspection (inspection_id) ON DELETE CASCADE,
    CONSTRAINT fk_inspection_incident_incident_report FOREIGN KEY (incident_id)
        REFERENCES incident_report (incident_id) ON DELETE CASCADE
);
-- the PK serves lookups by inspection_id; this index serves lookups by incident_id
CREATE INDEX ix_inspection_incident_incident_id ON inspection_incident (incident_id);

-- Multivalued attribute of INSPECTION
CREATE TABLE inspection_note (
    inspection_id   int          NOT NULL,
    note            varchar(500) NOT NULL,
    CONSTRAINT pk_inspection_note PRIMARY KEY (inspection_id, note),
    CONSTRAINT fk_inspection_note_inspection FOREIGN KEY (inspection_id)
        REFERENCES inspection (inspection_id) ON DELETE CASCADE
);

-- D4: no incident or finding FKs; exactly one target. V003: worker required, 'Assigned' retired
CREATE TABLE maintenance_order (
    order_id              int GENERATED ALWAYS AS IDENTITY,
    order_date            timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    description           varchar(500) NOT NULL,
    priority              varchar(20)  NOT NULL,
    order_status          varchar(30)  NOT NULL,
    date_completed        timestamp(0) NULL,
    stop_id               int          NULL,
    vehicle_id            int          NULL,
    maintenance_worker_id int          NOT NULL,
    CONSTRAINT pk_maintenance_order PRIMARY KEY (order_id),
    CONSTRAINT fk_maintenance_order_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id),
    CONSTRAINT fk_maintenance_order_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id),
    CONSTRAINT fk_maintenance_order_maintenance_worker FOREIGN KEY (maintenance_worker_id)
        REFERENCES maintenance_worker (user_id),
    -- D4: each order targets exactly one stop or one vehicle
    CONSTRAINT ck_maintenance_order_one_target CHECK (
        (stop_id IS NOT NULL AND vehicle_id IS NULL) OR
        (stop_id IS NULL AND vehicle_id IS NOT NULL)),
    CONSTRAINT ck_maintenance_order_priority CHECK (priority IN ('Low', 'Medium', 'High', 'Urgent')),
    CONSTRAINT ck_maintenance_order_status CHECK (order_status IN
        ('Open', 'In Progress', 'Completed', 'Cancelled')),
    -- date_completed is filled exactly when the order is Completed
    CONSTRAINT ck_maintenance_order_completion CHECK (
        (order_status = 'Completed'  AND date_completed IS NOT NULL) OR
        (order_status <> 'Completed' AND date_completed IS NULL)),
    CONSTRAINT ck_maintenance_order_completed CHECK (date_completed IS NULL OR date_completed >= order_date),
    CONSTRAINT ck_maintenance_order_completed_not_future CHECK (date_completed IS NULL
                                                                OR date_completed <= localtimestamp(0))
);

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

/* =====================================================================
   8. Planning and evaluation
   ===================================================================== */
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

-- Multivalued attribute of EVALUATION
CREATE TABLE evaluation_comment (
    evaluation_id   int          NOT NULL,
    comment_text    varchar(500) NOT NULL,
    CONSTRAINT pk_evaluation_comment PRIMARY KEY (evaluation_id, comment_text),
    CONSTRAINT fk_evaluation_comment_evaluation FOREIGN KEY (evaluation_id)
        REFERENCES evaluation (evaluation_id) ON DELETE CASCADE
);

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

-- M:N PLANNING_PROPOSAL-ROUTE
CREATE TABLE proposal_route (
    proposal_id     int NOT NULL,
    route_id        int NOT NULL,
    CONSTRAINT pk_proposal_route PRIMARY KEY (proposal_id, route_id),
    CONSTRAINT fk_proposal_route_planning_proposal FOREIGN KEY (proposal_id)
        REFERENCES planning_proposal (proposal_id) ON DELETE CASCADE,
    CONSTRAINT fk_proposal_route_route FOREIGN KEY (route_id)
        REFERENCES route (route_id) ON DELETE CASCADE
);

-- M:N PLANNING_PROPOSAL-STOP
CREATE TABLE proposal_route_stop (
    proposal_id     int NOT NULL,
    stop_id         int NOT NULL,
    CONSTRAINT pk_proposal_route_stop PRIMARY KEY (proposal_id, stop_id),
    CONSTRAINT fk_proposal_route_stop_planning_proposal FOREIGN KEY (proposal_id)
        REFERENCES planning_proposal (proposal_id) ON DELETE CASCADE,
    CONSTRAINT fk_proposal_route_stop_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id) ON DELETE CASCADE
);

/* ---------------------------------------------------------------------
   9. Verify and record
   --------------------------------------------------------------------- */
DO $$
DECLARE n int;
BEGIN
    SELECT count(*) INTO n FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    IF n <> 34 THEN -- the total DB tables should be 34, not including the infra tables. Here I modified the number to match the two infra tables Guatam provided. THIS IS A TEMPORARY SOLUTION!!!
        RAISE EXCEPTION 'Post-check failed: expected 34 tables in public, found %.', n;
    END IF;
END $$;

INSERT INTO meta.schema_history (version, description, type, script, notes, execution_time_ms, success)
VALUES (1, 'PostgreSQL baseline equivalent to SQL Server schema version 1', 'BASELINE',
        'baseline_from_sqlserver.sql',
        'Consolidates changes Ying recieved before reading week: 34 tables in public plus one in meta.schema_history.',
        (extract(epoch FROM clock_timestamp() - now()) * 1000)::int, true);

COMMIT;

/* ---------- verification (read-only) ---------- */
SELECT installed_rank, version, type, script, installed_by, installed_on, success
FROM meta.schema_history
ORDER BY installed_rank;
