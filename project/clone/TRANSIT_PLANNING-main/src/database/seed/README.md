# Seed data from real Calgary open data

We wanted our database to look like a real Calgary transit system, so wherever the City of Calgary publishes real data, we used it. This is the only seed data for our 34 tables.

Contains information licensed under the Open Government Licence – City of Calgary.

## What is real and what is not

| Data                                                  | Real?           | Where it comes from                                                                                                |
| ----------------------------------------------------- | --------------- | ------------------------------------------------------------------------------------------------------------------ |
| Communities: names, sector, area, centre point        | **real**        | City of Calgary, Community District Boundaries (dataset `surr-xmvs`)                                               |
| Population by community, age and sex                  | **real** (2019) | City of Calgary, Civic Census by Community, Age and Gender (dataset `vsk6-ghca`), 2019                             |
| With / without disability split                       | **estimate**    | 2019 counts × Calgary disability rates from the City's Disability Population Profile 2022                          |
| Routes, stops, stop order                             | **real**        | Calgary Transit GTFS feed (dataset `npk7-z3bj`)                                                                    |
| Schedules and every scheduled trip time               | **real**        | same feed                                                                                                          |
| Actual times, delays, cancellations, passenger counts | made up         | Calgary Transit doesn't publish these                                                                              |
| Vehicles and fleet numbers                            | made up         | numbered like a real fleet (CTrain cars 2xxx, buses 7xxx/8xxx, MAX buses 9xxx)                                     |
| Stop and vehicle features                             | made up         | made with fixed rules (CTrain platforms get more features than plain bus stops)                                    |
| Users, incidents, inspections, orders, proposals      | made up         | not public, and would be personal data                                                                             |
| Calgary Transit e-mail, phone, street, postal code    | **real**        | e-mail from calgarytransit.com, phone from the feed, mailing address PO Box 2100 Station M, T2P 2M5 from ab.211.ca |

Even the made-up rows point at real places. Incident 1, for example, is about the real 8 Street SW CTrain station (stop code 6827), but the incident itself never happened.

## Sources

| Source                                    | Link                                                                                             | Version used                                                                      |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------- |
| Calgary Transit GTFS feed                 | https://data.calgary.ca/download/npk7-z3bj/application%2Fzip                                     | service 13 Oct to 20 Dec 2026, downloaded 23 Nov 2026, SHA-256 `fc11f078…ea0ef1e` |
| Community District Boundaries             | https://data.calgary.ca/resource/surr-xmvs.json                                                  | downloaded 23 Nov 2026                                                            |
| Civic Census by Community, Age and Gender | https://data.calgary.ca/resource/vsk6-ghca.json                                                  | year 2019, the newest with age and sex                                            |
| Disability Population Profile 2022        | https://www.calgary.ca/content/dam/www/csps/cns/documents/Disability-Population-Profile-2022.pdf | Statistics Canada, Canadian Survey on Disability 2022                             |

We saved the two small downloads in `data/calgary_open_data/`. The GTFS feed is too big for the repo (10 MB zipped, 60 MB unzipped), so you download it when you need it and point the script at it.

## How the real data was turned into our tables

**Communities.** We picked 12 communities with very different service: inner city, older suburbs and new suburbs. Area and centre point are calculated from the City's boundary polygons.

**Population.** The census age groups add up exactly to ours:

| Our group | Census groups |
| --------- | ------------- |
| 0-14      | 0-4 + 5-14    |
| 15-24     | 15-19 + 20-24 |
| 25-44     | 25-34 + 35-44 |
| 45-64     | 45-54 + 55-64 |
| 65+       | 65-74 + 75+   |

The census also has an "other" gender column, which went into `sex = 'Other'`. Communities that lie in two wards have two rows per age group in the census, so we added them together. For example, Beltline totals 25,108 people, which matches its 2019 population.

**Disability (estimate).**

- The City's profile gives the share of people with a disability in Calgary: 21% of people aged 15-64, 42% of people 65+, 27% of women and 21% of men.
- We applied these rates to each age and sex group. The totals per age and sex stay exactly as in the census.
- The survey does not cover children. **For ages 0-14 we assumed 5%.** This is our assumption, not data. It is set as `CHILD_RATE` in the script.

**Routes.**

- The feed has 261 routes, which is too many for our project.
- We took the two busiest routes of each of our 12 communities (most weekday stop visits), plus both CTrain lines, MAX Orange and MAX Purple. That gives 23 real routes.
- We also added the Green Line, a real CTrain project that is only planned. It has status `Planned` and no stops.
- The feed only contains running routes, so every real route is `Active`.

**Stops.**

- These are all 1,184 stops on those routes, with their real stop code, name and position.
- `stop_type` comes from the routes that use the stop:
  - a stop served by the CTrain is an `LRT Station`
  - a stop whose name contains "Terminal" is a `Transit Terminal`
  - a MAX stop whose name contains "MAX" or "Station" is a `BRT Station`
  - everything else is a `Bus Stop`

**route_serves_stop.** This is the most common weekday stop order in one direction, followed by the way back.

**community_stop.** A stop belongs to a community when its position lies inside the City's boundary of that community. 712 of the stops are outside our 12 communities, so they have no community. That is expected.

**Schedules.**

- There is one schedule per route and day type.
- On Remembrance Day (11 November 2026) the feed runs the Saturday timetable, so the Holiday schedules copy it.
- `frequency` is the average number of minutes between departures in one direction.
- When the last trip ends after midnight, `end_time` is 23:59, because the column is a time of day.

**Trips.**

- These are all 16,409 real scheduled trips of our routes. Most are from 9 to 15 November 2026, which includes the holiday; the rest (701) are the 30 November trips of routes 201, 1 and MO, which are still `Scheduled`.
- The scheduled departure and arrival are the real first- and last-stop times.
- The made-up parts are:
  - the actual times
  - one cancellation in every 61 trips
  - passenger counts (never more than the vehicle holds; check 17 confirms it)
  - one trip still `In Progress`

**Vehicles.**

- Each vehicle covers one "block" from the feed. A block is one vehicle's day of work.
- Because of that, no vehicle is ever on two trips at the same time. Check 16 confirms it.

## Files

| File                           | Made by                   | Rows                                                                               |
| ------------------------------ | ------------------------- | ---------------------------------------------------------------------------------- |
| `01_users.sql`                 | written by hand (made up) | 34 users                                                                           |
| `02_communities.sql`           | script                    | 12 communities, 360 population rows                                                |
| `03_network.sql`               | script                    | 1 provider, 24 routes, 1,184 stops, 1,398 route-stop rows, 472 community-stop rows |
| `04_service.sql`               | script                    | 92 schedules, 266 vehicles, 16,409 trips                                           |
| `05_features.sql`              | script                    | 16 feature types, 1,390 vehicle features, 1,700 stop features                      |
| `06_incidents_inspections.sql` | written by hand           | 24 incidents, 15 inspections, 15 orders, 17 findings                               |
| `07_planning.sql`              | written by hand           | 8 proposals, 6 evaluations                                                         |
| `99_check_seed.sql`            | written by hand           | read-only checks                                                                   |

Files 02 to 05 come out of our script `src/scripts/build_calgary_seed.py`, so don't edit them by hand: change the script and run it again. Files 06 and 07 find stops by their real stop code, routes by route number, and trips by route number and departure time. If a lookup finds nothing, or more than one trip, the file stops with an error instead of saving wrong links.

## How to run it on your local database

Build the database as described in [How to build the database](../../../README.md#how-to-build-the-database) in the root README. Step 5 there loads this folder.

Some safety rules we built in:

- Each file is one transaction.
- Each file refuses to run if its tables already have rows, or if the file before it was not run.
- Run it on Neon only when the team agrees, and only if Neon is at the latest migration version (apply any missing migrations there first) with empty tables.

Load this folder only once into an empty database. To start over, delete and recreate your local `neondb`.

## What the real data shows (SDG 11.2.1)

The third result of `99_check_seed.sql` compares our communities. These numbers are from the test run:

| Community                | People (2019) | Trips on Mon 9 Nov per 1,000 people |
| ------------------------ | ------------- | ----------------------------------- |
| Evanston                 | 17,678        | 11.9                                |
| Mahogany                 | 11,773        | 14.1                                |
| Beltline                 | 25,108        | 21.6                                |
| Tuscany                  | 19,857        | 24.4                                |
| Bowness                  | 11,132        | 24.4                                |
| ...                      |               |                                     |
| Sunnyside                | 4,219         | 105.0                               |
| Downtown Commercial Core | 8,662         | 131.0                               |

So the two newer suburbs, Evanston and Mahogany, get the least service per resident, and the inner city gets the most. We didn't plan this; it is simply what the real data shows.

Two limits when we write this up:

- We only loaded 23 routes, so trip counts are lower than the real total for every community.
- The population is from 2019. Newer communities like Cornerstone have grown a lot since then.

## Limits to mention in the report

- The census is from 2019, the last civic census that asked age and gender.
- The disability split is an estimate, and the rate for children is our own assumption.
- Only 23 of 261 routes and one week of trips are loaded.
- Actual times, delays, passenger counts, vehicles and features are made up.
- Every 53rd completed trip has no passenger count (NULL = not counted): 292 trips. `AVG` skips NULL, which is what we want; do not replace NULL with 0.
- Every real route is `Active`. Only the Green Line shows `Planned`, and no route is `Suspended` or `Discontinued`.

## Tested

Tested on PostgreSQL 18 with the baseline plus `V002` to `V006`:

- Files 01 to 07 load without errors, and all 17 checks in `99_check_seed.sql` are ok.
- Running a file a second time, or out of order, is stopped by its guard.
- The view `v_trip_delay` returns 15,450 completed trips, with delays from -4 to +29 minutes.

## Tools

PostgreSQL 18, pgAdmin 4 and Python 3. The choice of sources and communities, the rules the data follows and the testing are our own, and we reviewed and ran every file ourselves.
