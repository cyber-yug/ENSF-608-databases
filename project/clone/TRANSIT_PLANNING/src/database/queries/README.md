# Queries

ENSF 608, Group 12. Query development: Gautam Patel and Ying Tao. Reviewed by Tirth Parmar.

This folder has one SQL file per question from our query plan. Each file starts with a short comment that says what the question is and which tables it uses. All the Q files only read data, so they are safe to run on Neon too.

## How to run

1. Build the database first: the baseline, migrations `V002` to `V006`, then seed files `01` to `07`.
2. Q01 and Q02 need `V006` (PostGIS). The other files work without it.
3. Open a file in pgAdmin, make sure nothing is selected, and press F5.

## Files

| File | What it answers | Result on our data |
|---|---|---|
| Q01 | Nearest active stop to each community, and whether it meets the 500 m / 1 km rule | All 12 communities meet it |
| Q02 | % of people with access, by age, sex and disability | 100% for every group |
| Q03 | Trips and stops per 1,000 residents | Evanston gets the least service, Downtown the most |
| Q04 | Communities with more seniors or people with a disability but less service | Beltline and Bowness |
| Q05 | Average delay per route | Route 124 is the worst, the CTrain lines the best |
| Q06 | Delay by time of day | Evening peak is the worst |
| Q07 | Routes that are crowded at peak hours | 5 routes: 115, 74, MP, MO, 59 |
| Q08 | Cancellation rate per route and day type | Route 422 is the highest |
| Q09a | Stops missing shelter, lighting or accessibility features, per community | Bowness: 52 of 55 stops have no accessibility feature |
| Q09b | Same as Q09a, but listed stop by stop | 1,124 stops |
| Q10 | % of stops with an accessibility feature, per community | From 5.5% (Bowness) to 34.6% (Bridgeland) |
| Q11 | Features in Poor or Critical condition | 55 rows |
| Q12 | Incidents per mode and category (Sep to Nov 2026) | 23 incidents |
| Q13 | Stops with the most maintenance orders in the last 6 months | 6 stops |
| Q14 | Full story of each incident, from report to work order | 32 rows |
| Q15 | Average days to finish a maintenance order, by priority | Urgent took 14.2 days |
| Q16 | Proposals with their score, cost and cost per resident | Proposal 4 has the best score |
| Q17 | Inspections done with an expired certificate | 1 (inspection 11) |
| Q18 | Accessibility reports from wheelchair users | 4 reports, 2 still open |
| DEMO | INSERT, UPDATE and DELETE for the live demo | Ends with ROLLBACK, nothing is saved |

## Good to know

- Q01 and Q02 show 100% access because every community has a stop within about 360 m of its centre. The real differences between communities show up in Q03, Q04, Q09 and Q10.
- Q13 and Q18 use 26 Nov 2026 as "today", so the results stay the same. On live data, change it to `current_date`.
- Actual trip times, passenger counts, incidents and orders are made up. Routes, stops, timetables and population are real Calgary data.
- We don't use `SELECT *`. `count(*)` is fine because it just counts rows.

## Testing

We ran every file on PostgreSQL 18 with PostGIS, on a fresh database with all migrations and seed data. Q03 to Q18 and the demo were also tested without PostGIS.
