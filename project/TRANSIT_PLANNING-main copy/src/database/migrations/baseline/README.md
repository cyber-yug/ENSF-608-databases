# Baseline, one file per table

Written by Yug Patel, Group 12. Last updated 2026-11-12.

This folder has the baseline (version 1) of the ITPMS database again, but split into one SQL file per table, with an undo file for each. A `B` file is the forward file for one table and the matching `UB` file is its undo.

`schema/baseline_from_sqlserver.sql` already creates the 34 tables in one go. That file is the one that was applied to the shared database, and it stays the reference. The files here build **exactly the same structure**, one table at a time, so that each table can be reviewed, tested and explained on its own. I copied the table definitions from the single-file baseline without changing them.

Both ways give version 1. Use one or the other on a database, never both.

## When to use these files

| Situation | What to do |
|---|---|
| The shared Neon database (`dev` or production) | **Do not run anything from this folder.** The tables already exist there. Every file checks for that and stops. |
| A new empty local or test database, quick setup | Run `schema/baseline_from_sqlserver.sql`. |
| A new empty local or test database, step by step | Run the files in this folder in the order below. |
| Changing a table after the baseline | Not here. Make a new `V` file in `migrations/`, as the README there explains. |

## Files and order

Run them in number order. The number is the dependency order: a table always comes after the tables it points to with a foreign key. There is no circular reference in the schema, so no foreign key had to be added later in a separate step.

| File | Creates | Needs first |
|---|---|---|
| `B000__create_schema_history.sql` | schema `meta` and the log table `meta.schema_history` | nothing |
| `B001__create_app_user.sql` | `app_user` | - |
| `B002__create_employee.sql` | `employee` | B001 |
| `B003__create_rider.sql` | `rider` | B001 |
| `B004__create_rider_accessibility_need.sql` | `rider_accessibility_need` | B003 |
| `B005__create_planner.sql` | `planner` | B002 |
| `B006__create_inspector.sql` | `inspector` | B002 |
| `B007__create_maintenance_worker.sql` | `maintenance_worker` | B002 |
| `B008__create_community.sql` | `community` | - |
| `B009__create_demographic.sql` | `demographic` | B008 |
| `B010__create_transport_mode.sql` | `transport_mode` | - |
| `B011__create_postal_area.sql` | `postal_area` | - |
| `B012__create_provider.sql` | `provider` | B011 |
| `B013__create_route.sql` | `route` | B010, B012 |
| `B014__create_stop.sql` | `stop` | - |
| `B015__create_route_serves_stop.sql` | `route_serves_stop` | B013, B014 |
| `B016__create_community_route_stop.sql` | `community_route_stop` | B008, B014 |
| `B017__create_schedule.sql` | `schedule` | B013 |
| `B018__create_vehicle.sql` | `vehicle` | B012, B010 |
| `B019__create_trip.sql` | `trip` | B017, B018 |
| `B020__create_feature_type.sql` | `feature_type` | - |
| `B021__create_vehicle_feature.sql` | `vehicle_feature` | B018, B020 |
| `B022__create_stop_feature.sql` | `stop_feature` | B014, B020 |
| `B023__create_incident_report.sql` | `incident_report` | B003, B014, B019, B013 |
| `B024__create_inspection.sql` | `inspection` | B006, B014 |
| `B025__create_inspection_incident.sql` | `inspection_incident` and its index | B024, B023 |
| `B026__create_inspection_note.sql` | `inspection_note` | B024 |
| `B027__create_maintenance_order.sql` | `maintenance_order` | B014, B018, B007 |
| `B028__create_inspection_finding.sql` | `inspection_finding` | B024, B020, B027 |
| `B029__create_planning_proposal.sql` | `planning_proposal` | B005 |
| `B030__create_evaluation.sql` | `evaluation` | B029, B005 |
| `B031__create_evaluation_comment.sql` | `evaluation_comment` | B030 |
| `B032__create_proposal_community.sql` | `proposal_community` | B029, B008 |
| `B033__create_proposal_route.sql` | `proposal_route` | B029, B013 |
| `B034__create_proposal_route_stop.sql` | `proposal_route_stop` | B029, B014 |
| `B999__record_baseline.sql` | one row in `meta.schema_history` (version 1) | all of the above |

The names follow the same format as the `V` files: letters, 3 digits, two underscores, short name. The `B` prefix keeps these files apart from the `V` files, so their numbers can never clash with a version number. The undo files are in `undo/` and start with `UB`, so they cannot be confused with `U002`, which is the undo of version 2.

## What is inside each file

Every `B` file has the same four parts:

1. A header: file number, table, purpose, which files it needs, and its undo file.
2. `BEGIN;` and a **guard block**. The guards stop the file before it changes anything if
   - the database is not called `neondb` (same rule as the single-file baseline),
   - `meta.schema_history` is missing (B000 was not run),
   - the baseline is already recorded as applied in this database,
   - the table already exists, or
   - a parent table is missing (the files were run out of order).
3. The `CREATE TABLE` statement, with its primary key, foreign keys, `UNIQUE`, `CHECK`, `DEFAULT` and identity definitions. Where the baseline has an index or a comment for the table, it is in the same file.
4. `COMMIT;`

Because each file is one transaction, a file that fails changes nothing. Fix the cause and run the same file again.

## Migration history

The team's log is `meta.schema_history`, and the baseline is **one version**: version 1.

- The 34 table files do **not** write to the log. Whether a table file has been applied is visible from the database itself (the table exists), and the guards use that.
- `B999__record_baseline.sql` checks that all 34 tables exist, by name, and then writes **one** row: version 1, type `BASELINE`, script `baseline/B001-B034`. It refuses to run if version 1 is already recorded.
- So a database built from this folder has the same history as one built from the single-file baseline: exactly one row for version 1. `V002`, `V003` and later files work on top of either.

Why not 34 rows? The `version` column is one number per change, and the next free number is `max(version) + 1`. Thirty-four rows would either all carry version 1, which looks like a version applied 34 times, or would use up versions 1 to 34 and clash with `V002`. One row keeps every database's log the same.

The helper functions of version 2 (`meta.start_migration`, `meta.finish_migration`) are not used here. They don't exist yet when the baseline runs, and the baseline keeps the history format it always had.

### The shared Neon database: nothing to adopt

The shared database was built from the single-file baseline and already has its version 1 row. Do not add rows for these files there: they were never run on it, and a row would be a false record. To confirm that the shared database matches these files, run the two read-only tests on it:

- `tests/baseline_migrations/T01_structure_check.sql` (structure is the same as the baseline)
- `tests/baseline_migrations/T03_history_check.sql` (the log is consistent)

## PostGIS

None of the 34 tables uses a PostGIS data type, so no file here creates a PostGIS object. Locations are plain `latitude` and `longitude` numbers.

PostGIS does put one table of its own, `spatial_ref_sys`, into `public`. That table is not ours, so the checks don't count it:

- `B000` allows tables that belong to an extension, and `schema_migrations`, to be in `public` already. Any other table makes it stop.
- `B999` checks for the 34 tables **by name**. It doesn't count how many tables `public` has.

The single-file baseline still counts every table in `public`, so it stops when PostGIS's table is there. A fix is proposed to Ying in `reports/proposed_fixes_for_ying.md`. Her file is unchanged until she decides.

## Undo files

`undo/UB001__...` to `undo/UB034__...` reverse the matching `B` file with `DROP TABLE`.

- **They are destructive.** `DROP TABLE` removes the table and everything defined on it. The only way back is to run the `B` file again.
- Run them in **reverse order**: `UB034` first, `UB001` last. There is no `CASCADE` in any of them. If a table or view still depends on the table, PostgreSQL stops with an error; undo that object first.
- Each undo file refuses to run if the table has any rows, if the table does not exist, or if the baseline is already recorded as applied. So an undo file cannot remove a table from a finished database, and it can never remove a table that has data.
- They are for your own local or test database, while a build is still in progress (before `B999`). Never run one on the shared database, and never run one automatically.

Limits, on purpose:

- There is no undo for `B000`. The log is append-only and no script drops it.
- There is no undo for `B999`. Once the baseline is recorded, the undo files stop working. To throw away a finished test build, drop that test database.

## Tests

The scripts are in `tests/baseline_migrations/`, and the results of the last run are in `reports/baseline_migration_verification.md`.

| Script | Checks | Changes data? |
|---|---|---|
| `T01_structure_check.sql` | 34 tables with the same columns, keys, constraints and index as the baseline (version 1) or as version 4; it finds out which itself | No, read-only |
| `T02_constraints_and_relationships.sql` | valid rows accepted, invalid rows rejected, joins along the relationships. Needs version 4 | No, it rolls back; use a local or test database with empty tables |
| `T03_history_check.sql` | the log is consistent | No, read-only |
| `T04_postgis_distance.sql` | a distance can be calculated from latitude and longitude where PostGIS is installed | No, read-only |
| `T05_migration_workflow.sql` | the helper functions of version 2 | No, it rolls back; local or test database |
| `T06_v004_constraints.sql` | version 4: new names, and NULL rejected in the 10 reviewed columns | No, it rolls back; local or test database with empty tables |
| `run_local_tests.sh` | everything above on a private test server, plus V004, U004 and loading `src/database/seed/` | Only on that test server |
| `check_migration_files.sh` | file names and version numbers, no database needed | No |

## Rules

1. Do not edit a `B` file to change a table. A change is a new `V` file in `migrations/`.
2. If the single-file baseline is ever corrected, correct the matching `B` file in the same commit and run `T01` on a fresh build of each.
3. Never run a file from this folder on the shared database.

## AI use

The course asks us to say when an AI tool was used and how. The table definitions in these files are our own, copied unchanged from `schema/baseline_from_sqlserver.sql`. I used Claude (Anthropic) to help split them into separate files and to draft the guard blocks, the undo files, the helper functions of version 2, the test scripts and the READMEs. The files were run and tested on a local PostgreSQL 18.6 test server, and the results are in `reports/baseline_migration_verification.md`.

Reviewed by: _add the names of the team members who reviewed these files_.
