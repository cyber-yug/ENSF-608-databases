# Verification report: ITPMS migration system and version 4

Date: 2026-11-24, local run. Prepared for ENSF 608 Group 12 by Yug Patel.
This replaces the run of 2026-11-12 (130 checks, 129 passed, 1 skipped), which was made before V004 existed.

## What changed since the run of 12 November

- The tests were not in the repository. They are now in `tests/baseline_migrations/`.
- The migrations moved from `src/database/migrations/` to `src/migrations/`. The scripts use the new folder.
- `T02` uses the version 4 names (`community_stop`, `proposal_stop`, `community.area_m2`). Three of its invalid rows (N05, N08, N22) now fill the columns V004 made NOT NULL, so each one is still rejected for the reason in its label. It now runs on a database at version 4.
- New test `T06_v004_constraints.sql`: 22 tests for V004. It checks that version 4 is recorded, the old names are gone, the 7 renamed keys and checks exist, NULL is rejected in each of the 10 reviewed columns, and the renamed area check still works.
- `T01` detects whether it looks at version 1 or version 4 and compares with the right fingerprint.
- `T04` works before and after the rename.
- `run_local_tests.sh` has a new section 10. It covers: V004 refusing to run while a column still holds NULL, V004 and U004, T01, T02, T03, T05 and T06 at version 4, and loading the seed data (`src/database/seed/` 01 to 07 plus the 16 checks of `99_check_seed.sql`).

## Where it ran

| Item | Value |
|---|---|
| Test server | A temporary PostgreSQL 18.6 server on a laptop, created by `tests/baseline_migrations/run_local_tests.sh` and deleted at the end |
| Shared Neon database | **Not touched.** No connection was made to Neon. |

To repeat the run:

```bash
bash tests/baseline_migrations/run_local_tests.sh
```

## Result

| | Count |
|---|---|
| Checks executed | 150 |
| Passed | 149 |
| Failed | 0 |
| Skipped | 1 (T04 needs PostGIS, which is not installed on the laptop) |

Inside the test files: T02 48 of 48 passed, T05 21 of 21, T06 22 of 22. `check_migration_files.sh`: 12 of 12.

## Things the run found

- **N3 (`neon_dev_checks/N3_application_tables.sql`) already uses the version 4 names.** On a database that is still at version 1 it reports "32 of 34". That is expected there; the 2 missing tables are just the old names.
- **PostgreSQL 18 names every NOT NULL rule.** For example, `community_route_stop_stop_id_not_null`. V004 renames the tables, but these 4 internal names keep the old table name. They work the same, and nothing depends on the name. A later migration could rename them if the team wants it tidy.

## Not executed

| Item | Why | How to close it |
|---|---|---|
| Anything on Neon | No connection was made, on purpose | After team approval, follow `src/migrations/neon_dev_checks/README.md` |
| `T04` with real PostGIS | PostGIS is not installed on the laptop | Run `T04` on Neon (read-only) |
| Whether Neon is at version 4 | Could not be read | `N2_migration_versions.sql` |
| The constraints agreed at the team meeting | They are not written down in the repository | Compare the meeting list with V004 and T06 |

## Full output of the run

```text
Test server: 18.6 on 127.0.0.1:<test port> (temporary)

### 1. Single-file baseline (schema/baseline_from_sqlserver.sql)
PASS  1.1 baseline runs on an empty database
PASS  1.2 it creates 34 tables in public
PASS  1.3 T01 structure check: 11 checks pass
PASS  1.4 T02 is for version 4 and refuses a version 1 database
PASS  1.6 history queries A to E run before version 2
PASS  1.7 Neon dev checks N1 to N4 run before version 2
PASS  1.8 N3 uses the version 4 names, so on version 1 it misses the 2 renamed tables
PASS  1.9 N4 reports that PostGIS is not installed here
PASS  1.10 N2 shows version 1 applied as BASELINE

### 2. Per-table baseline: order and guards
PASS  2.01 wrong database name is refused
PASS  2.02 table file before B000 is refused
PASS  2.03 B000 runs
PASS  2.04 B000 twice is refused
PASS  2.05 child before parent is refused
PASS  2.06 B001 runs
PASS  2.07 B001 twice is refused
PASS  2.08 B999 before all tables is refused
PASS  2.09 the log is still empty (no false record)
PASS  2.10 B002 to B034 run in number order
PASS  2.11 34 tables exist

### 3. Undo files of the baseline
PASS  3.1 undo out of order is stopped (no CASCADE)
PASS  3.2 undo refuses a table that has rows
PASS  3.3 UB034 to UB001 run in reverse order
PASS  3.4 no application table is left
PASS  3.5 undo of a missing table is refused
PASS  3.6 B001 to B034 run again after the undo

### 4. Recording the baseline once
PASS  4.1 B999 runs
PASS  4.2 one row: version 1, BASELINE
PASS  4.3 B999 twice is refused
PASS  4.4 table file after B999 is refused
PASS  4.5 undo after B999 is refused
PASS  4.6 still exactly one log row

### 5. Same structure as Ying's baseline
PASS  5.1 schema-only pg_dump is identical (1509 lines)
PASS  5.2 T01 structure check: 11 checks pass
PASS  5.3 T06 is for version 4 and refuses a database without version 2
PASS  5.4 T03 history check: 7 checks pass

### 6. PostGIS compatibility (simulated: a table that belongs to an extension)
PASS  6.1 KNOWN ISSUE: Ying's original baseline stops when PostGIS's table is present
PASS  6.2 that stop rolled everything back (only the two other tables remain)
PASS  6.3 the proposed fix (reports/proposed_schema_fixes.patch) applies cleanly
PASS  6.4 with the proposed fix the baseline runs with spatial_ref_sys and schema_migrations present
PASS  6.5 public has the 34 tables plus those two
PASS  6.6 the extension table is untouched
PASS  6.7 T01 passes and lists the two other tables
PASS  6.8 N3 marks spatial_ref_sys as an extension table
PASS  6.9 the proposed fix does not change the schema that is built
PASS  6.10 B000 accepts a database with an extension table
PASS  6.11 B001 to B034 run there
PASS  6.12 B999 counts the 34 tables by name and records
PASS  6.13 B000 still refuses a real leftover table
SKIP  6.14 T04 distance calculation with real PostGIS
        why: PostGIS is not installed on this computer; run T04 on Neon (read-only)

### 7. Incremental migrations and automatic history
PASS  7.01 B files are refused where the single-file baseline ran
PASS  7.02a V003 before V002 is refused (the helpers do not exist yet)
PASS  7.02b that refusal left nothing behind
PASS  7.02 V002 runs after the per-table baseline (adds the helpers)
PASS  7.04 older log rows are unchanged by V002
PASS  7.05 older rows have an empty affected_objects
PASS  7.07 V002 twice is refused
PASS  7.03 V003 runs (adds the view v_trip_delay)
PASS  7.03a V003 recorded itself: what, where, file name
PASS  7.03b the view calculates a delay in minutes
PASS  7.02c V003 a second time is refused and adds no second row
PASS  7.06 log shows versions 1, 2, 3 in order
PASS  7.08 the 34 tables are still the approved structure
PASS  7.09 example migration is refused without its safety latch
PASS  7.10 example migration V004 runs as login mig_ying
PASS  7.11 WHO: the log holds the login that ran it
PASS  7.12 WHEN: the log holds the database time of the run
PASS  7.13 WHAT, WHERE, WHICH are recorded exactly
PASS  7.14 the change itself is there (new column)
PASS  7.15 running V004 again is refused
PASS  7.16 still exactly one row for version 4
PASS  7.17 a version out of order (6 before 5) is refused
PASS  7.18 a file name with one underscore is refused
PASS  7.19 a file name with another number is refused
PASS  7.20 a migration that fails in the middle reports the error
PASS  7.21 after the failure: no log row, no half-made change
PASS  7.22 finish without start is refused
PASS  7.23 statements sent one by one without BEGIN: refused at the first one
PASS  7.23a ... and the change after it never ran
PASS  7.23b start and change without finish: COMMIT is refused
PASS  7.23c ... and the change was undone
PASS  7.23d a selected part sent as one block (as pgAdmin does) is refused
PASS  7.23e ... and the change was undone
PASS  7.23f LIMIT: a statement run completely on its own is a manual change (applied, not recorded)
PASS  7.23g the marker table is empty between migrations
PASS  7.24 none of the refused attempts left a log row
PASS  7.25 concurrent run: exactly one of the two succeeds
PASS  7.26 concurrent run: the other one is told it is already applied
PASS  7.27 concurrent run: exactly one log row
PASS  7.28 after SET ROLE the migration still runs
PASS  7.29 WHO is still the login, not the borrowed role
PASS  7.30 undo out of order (4 while 6 is applied) is refused
PASS  7.31 U006 and U005 run in reverse order
PASS  7.32 example undo U004 runs
PASS  7.33 the undo is recorded as UNDO with who ran it
PASS  7.34 the undone change is gone (column removed)
PASS  7.35 undo twice is refused
PASS  7.36 after the undos the structure is the approved one again
PASS  7.37 U002 is refused while version 3 is still applied

### 8. Reading the history, and who may change it
PASS  8.1 read-only member can read the log and the view
PASS  8.2 read-only member cannot INSERT into the log
PASS  8.3 read-only member cannot UPDATE the log
PASS  8.4 read-only member cannot DELETE from the log
PASS  8.5 read-only member cannot record a migration
PASS  8.6 migration runner cannot UPDATE the log (append-only)
PASS  8.7 migration runner cannot DELETE from the log
PASS  8.8 history queries A to E run as the read-only member
PASS  8.9 query B shows the newest applied migration first
PASS  8.9a history queries A to E run in a read-only session
PASS  8.9b Neon dev checks N1 to N4 run in a read-only session
PASS  8.9c T01, T03 and T04 run in a read-only session
PASS  8.9d control: the same read-only session refuses a write
PASS  8.9e every query and check file is one statement that starts with SELECT or WITH
PASS  8.10 T03 history check: 7 checks pass
PASS  8.11 T05 workflow test
PASS  8.12 T05 left no log row behind

### 9. Versions 2 and 3 on a database built with the single-file baseline, and their undo
PASS  9.1 V002 runs on the single-file build
PASS  9.2 U002 runs when nothing later was recorded
PASS  9.3 helpers, view, marker table and column are gone
PASS  9.4 the undo is in the log; earlier rows are intact
PASS  9.5 V002 can be applied again after its undo
PASS  9.5a V003 runs and creates the view
PASS  9.5b U002 while version 3 is applied is refused
PASS  9.5c U003 runs and removes the view
PASS  9.5d the undo of version 3 is recorded
PASS  9.5e U002 now refuses: it would delete recorded objects
PASS  9.5f V003 can be applied again after its undo
PASS  9.6 T03 history check still passes

### 10. Version 4 (names and NOT NULL), its undo, and the seed data
PASS  10.01 V004 stops while a target column still holds NULL
PASS  10.02 ... and changed nothing (old name, no version 4 row)
PASS  10.03 V004 runs
PASS  10.04 V004 recorded itself: what, which file, who
PASS  10.05 V004 twice is refused
PASS  10.06 T01 structure check at version 4: 11 checks pass
PASS  10.06a N3 finds 34 of 34 application tables at version 4
PASS  10.07 T03 history check: 7 checks pass
PASS  10.08 T06 version 4 names and NOT NULL rules
PASS  10.09 T02 constraints and relationships at version 4
PASS  10.10 T02 and T06 left no rows behind
PASS  10.11 T05 workflow test at version 4
PASS  10.12 U004 runs
PASS  10.13 after U004 the structure is exactly version 1 again (T01)
PASS  10.14 U004 twice is refused
PASS  10.15 V004 can be applied again after its undo
PASS  10.16 seed files 01 to 07 load in order
PASS  10.17 seed: no table is empty
PASS  10.18 seed: the 16 rule checks of 99_check_seed.sql are ok
PASS  10.19 seed: a seed file run a second time is refused
PASS  10.20 T03 history check still passes with data

### 11. Files on disk
PASS  11.1 check_migration_files.sh: all file checks pass

LOCAL TEST RESULT: 150 checks: 149 passed, 0 failed, 1 skipped
```
