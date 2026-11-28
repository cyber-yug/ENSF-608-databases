# Inclusive Transit Planning and Management System

ENSF 608 Database Project — Group 12

## Overview

The Inclusive Transit Planning and Management System was designed for city transit planners, inspectors, transit staff, and riders. Planners used the system to identify communities with limited public-transit access, compare community population characteristics with available service, and create proposals for new or improved routes, stops, and transit infrastructure. Transit staff and inspectors managed routes, stops, schedules, vehicles, inspections, maintenance activities, and service conditions. Riders were able to view transit information and submit safety, accessibility, maintenance, or service reports.

The system operationalized target 11.2 through indicator 11.2.1: the proportion of the population with convenient access to public transport by sex, age, and persons with disabilities. The UN Extended Report 2026 showed that access rose only from 51.5% to 60.4% between 2020 and 2025, and that low-capacity modes provided 78% of it.

## Planned Features

- **Transit planning:** Compare community population characteristics with available service and propose new or improved routes, stops, and transit infrastructure.
- **Service management:** Manage routes, stops, schedules, trips, vehicles, and service conditions.
- **Safety and maintenance:** Record inspections, findings, stop features, and maintenance orders.
- **Rider reporting:** Allow riders to view transit information and submit safety, accessibility, maintenance, or service reports.
- **Evaluation:** Assess planning proposals and transit-access improvements.

## Database Scope

The database was designed to manage five main categories of information:

- Transit network: transport modes, operators, routes, stops, schedules, and trips.
- Community and population: communities and population groups by characteristics such as age, sex, and disability status.
- Management: service status, route schedules, trips, and route service information.
- Safety and maintenance: stop features, inspections, inspection findings, rider incident reports, and maintenance orders.
- Planning and evaluation: proposals for transit improvements and evaluations of completed or proposed changes.

## Team Responsibilities

| Role                          | Team member(s)                                         | Reviewer(s)                                  |
| ----------------------------- | ------------------------------------------------------ | -------------------------------------------- |
| Conceptual database modelling | Fernando Javier Rios Lucia, Tirth Shaileshkumar Parmar | Yug Dipakkumar Patel                         |
| Logical database modelling    | Yug Dipakkumar Patel, Tirth Shaileshkumar Parmar       | Fernando Javier Rios Lucia                   |
| Database implementation       | Gautam Patel, Yug Dipakkumar Patel, Ying Tao           | Tirth Shaileshkumar Parmar                   |
| Data population               | Tirth Shaileshkumar Parmar, Yug Dipakkumar Patel       | Ying Tao                                     |
| Query development             | Gautam Patel, Ying Tao                                 | Tirth Shaileshkumar Parmar                   |
| Normalization                 | Gautam Patel, Ying Tao, Yug Dipakkumar Patel           | Fernando Javier Rios Lucia                   |
| Database testing              | Fernando Javier Rios Lucia, Tirth Shaileshkumar Parmar | Gautam Patel, Yug Dipakkumar Patel, Ying Tao |
| Documentation                 | All team members                                       | N/A                                          |
| Project management            | All team members                                       | N/A                                          |

## Repository structure

| Folder                                                          | Contents                                                                            |
| --------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `docs/`                                                         | Proposal, ER diagram, logical model, normalization report, final presentation       |
| [`src/database/schema/`](src/database/schema/README.md)         | Create the database and the baseline schema (34 tables, version 1)                  |
| [`src/database/migrations/`](src/database/migrations/README.md) | Numbered changes after the baseline with their undo files                           |
| [`src/database/seed/`](src/database/seed/README.md)             | Seed data from Calgary and business rules checks                                    |
| [`src/database/queries/`](src/database/queries/README.md)       | Queries Q01–Q18, the INSERT/UPDATE/DELETE demo, and the document with their outputs |
| `src/scripts/`                                                  | build_calgary_seed.py                                                               |
| `data/calgary_open_data/`                                       | Data used by the seed script                                                        |
| [`tests/`](tests/README.md)                                     | Constraint tests and their results                                                  |

## How to build the database

Requirements: PostgreSQL 18, the PostGIS extension and pgAdmin 4.

1. Create an empty database named `neondb` (`src/database/schema/00_create_database.sql`, or in pgAdmin). The scripts check this name.
2. In that database, enable PostGIS: `CREATE EXTENSION IF NOT EXISTS postgis;`. The baseline checks for it, and Q01 and Q02 use it.
3. Run `src/database/schema/baseline_from_sqlserver.sql` (version 1).
4. Run `src/database/migrations/V002` to the last version in number order.
5. Run `src/database/seed/01_...` to `07_...` in order, then `99_check_seed.sql`. It returns three results; in the second one (the rules), every row must say `ok = true`. pgAdmin shows only the last result of a file, so select that query on its own and run it to see the rules.
6. Run any file in `src/database/queries/`.

## Shared cloud database (Neon)

The team's shared database runs on [Neon](https://neon.tech), a hosted PostgreSQL service. It is built the same way as a local database (same baseline, migrations and seed), so everyone works against the same data.

- **Database:** `neondb`.
- **Branches:** the team works only on the `dev` branch; production is not touched.
- **Current state:** The database is at version 7 (V007), and the seed data is loaded. PostGIS is enabled.
- **Access:** One team member, the database owner, configured the Neon database (created the roles, set the passwords and shared the connection details) and invited the other members. With those details, each member connects from their own computer, for example in pgAdmin. Connection details are never committed to this repository.
- **Before changing anything:** run the read-only checks in [`neon_dev_checks/`](src/database/migrations/neon_dev_checks/README.md) and confirm that the pgAdmin connection is the `dev` branch.
- **Changes:** only through migration files, after they have worked on a local database and the team has agreed. See the [migrations README](src/database/migrations/README.md).

## Known limitations

1. **The `stop` table has no attribute that says whether a stop exists or is only planned.**
   Unlike `route`, which has `route_status` (Planned, Active, ...), every row in `stop` is treated as an existing stop.
   Example: stop `7190` (stop_id 837, EB Symons Valley PY @ Evanspark BV NW) appears in `proposal_stop` for proposal 3 (New Route) and proposal 4 (Accessibility Upgrade). It is an existing stop served by route 115, but nothing in `stop` says so, so it can be mistaken for a proposed stop.
   Impact: a planned stop cannot be stored, so a `New Stop` proposal can only be linked to an existing nearby stop, and the planned stop's location is not recorded.
   Future work: add a `stop_status` attribute (for example Active / Planned), as `route` already has with `route_status`.
