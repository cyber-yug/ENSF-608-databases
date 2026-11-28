# Verification report: ITPMS migration system

Date: 2026-11-12, final local run. Prepared for ENSF 608 Group 12 by Yug Patel.

## What was verified, and where

| Item | Value |
|---|---|
| Files under test | `src/database/schema/` (Ying's original files, unchanged), `src/database/migrations/` (baseline, undo, V002, U002, V003, U003, templates, example, history queries, Neon dev checks) |
| Reference | `src/database/schema/baseline_from_sqlserver.sql` (version 1) |
| Test server | A temporary PostgreSQL 18.6 server on a laptop, created by `tests/baseline_migrations/run_local_tests.sh` and deleted at the end of the run |
| How the files were run | With `psql`, one file at a time, stopping at the first error |
| Shared Neon database | **Not touched.** No connection was made to Neon `dev` or production. |

To repeat the run: `bash tests/baseline_migrations/run_local_tests.sh`

## Result

| | Count |
|---|---|
| Checks executed | 130 |
| Passed | 129 |
| Failed | 0 |
| Skipped | 1 |

The skipped check is the distance calculation with real PostGIS (`T04`). PostGIS is not installed on the test computer.

Some checks run a whole SQL test file. Inside those files:

| Test file | Tests inside | Times run | Result each time |
|---|---|---|---|
| `T01_structure_check.sql` | 11 | 5 | 11 pass |
| `T02_constraints_and_relationships.sql` | 48 | 2 | 48 passed, 0 failed |
| `T03_history_check.sql` | 7 | 3 | 7 pass |
| `T05_migration_workflow.sql` | 21 | 1 | 21 passed, 0 failed |
| `check_migration_files.sh` | 12 | 1 | 12 passed, 0 failed |

### What happened right after Ying's files were restored

The three files in `src/database/schema/` were put back to her originals, and the test script was run again **without changing it**. Result: 98 checks, 94 passed, 3 failed, 1 skipped.

| Failed check | What it showed |
|---|---|
| 6.1 single-file baseline with `spatial_ref_sys` and `schema_migrations` present | `Post-check failed: expected 34 tables in public, found 36.` |
| 6.2 public has the 34 tables plus those two | 2 tables: the baseline had rolled itself back |
| 6.4 T01 on that database | only 1 of 11 checks, because the tables were not there |

All three have one cause: the last check of the original baseline counts every table in `public`. The fix is proposal 1 in `reports/proposed_fixes_for_ying.md` and needs Ying's approval. Proposals 2 and 3 (database name, README) do not affect any test.

The test script was then updated to say this honestly: with the original file it expects that error and reports it as a known issue (6.1, 6.2), and it tests the proposed fix from the patch file on a temporary copy (6.3 to 6.9). Nothing else failed.

### Versions 2 and 3 swapped (last change)

The trip delay view was version 2 and wrote its own INSERT into the log. Because it had never been run on Neon or pushed, the order was changed: the helper functions are now version 2 and the view is version 3, recorded by the helpers. No migration file writes to the log by hand any more. The tests for this order were added and the whole script was run again: 130 checks, 129 passed, 0 failed, 1 skipped.

## Checks by section

| Section | What it covers | Checks | Passed |
|---|---|---|---|
| 1 | Single-file baseline on an empty database; T01, T02; history queries and Neon checks on the plain version 1 schema | 10 | 10 |
| 2 | Per-table baseline: order and guards | 11 | 11 |
| 3 | Undo files of the baseline | 6 | 6 |
| 4 | Recording the baseline once | 6 | 6 |
| 5 | Same structure as Ying's baseline (pg_dump comparison, T01, T02, T03) | 4 | 4 |
| 6 | PostGIS compatibility (simulated), known issue and proposed fix | 14 | 13, 1 skipped |
| 7 | Incremental migrations, dependencies, automatic history, partial runs, concurrency, undo | 49 | 49 |
| 8 | Reading the history, permissions, read-only proof, T03, T05 | 17 | 17 |
| 9 | Versions 2 and 3 on the single-file build, and their undo | 12 | 12 |
| 10 | Files on disk | 1 | 1 |

## Who, when, what, where, version and file name

The example migration was run as a test login `mig_ying`, as a complete file. The log row then held:

| Recorded | Value found | Check |
|---|---|---|
| WHO | `mig_ying` (and still `mig_ying` after `SET ROLE` to a group role) | 7.11, 7.29 |
| WHEN | the database time of the run, within the same minute | 7.12 |
| WHAT | the exact description from the file | 7.13 |
| WHERE | `public.trip` | 7.13 |
| Version | 4 | 7.13 |
| File name | `V004__example_add_trip_cancellation_reason.sql` | 7.13 |

The same is checked for an undo (7.33) and again inside `T05` (W07 to W09). The row is written only when the complete file runs: see the next section.

## Running only part of a file

| Situation | Result | Check |
|---|---|---|
| Statements sent one by one without `BEGIN` | Refused at the first statement; the change never ran | 7.23, 7.23a |
| `BEGIN`, start, change, `COMMIT`, but no finish | COMMIT refused; change undone | 7.23b, 7.23c |
| Start and change sent as one block without `BEGIN`, finish or `COMMIT` | Refused; change undone | 7.23d, 7.23e |
| Finish without start | Refused; nothing saved | 7.22 |
| A change statement completely on its own | **Applied and not recorded** | 7.23f |
| Marker table after all of the above | Empty | 7.23g |
| None of the refused attempts left a log row | 0 rows | 7.24 |

The fifth row is a limit, not a bug: a statement run without the helper functions is a manual change. Recording those is the auditing phase, which was not started.

These were run with `psql`, in both ways a client can send statements. pgAdmin itself was not used.

## Dependencies and conflicts of V002 and V003

| Check | Result |
|---|---|
| V003 before V002 is refused (the helper functions do not exist yet) and leaves nothing behind | 7.02a, 7.02b |
| V002 (helpers) runs on version 1, and a second time is refused | 7.02, 7.07, 9.1 |
| V002 leaves the row of version 1 byte-for-byte unchanged | 7.04, 7.05 |
| V003 (view) runs on version 2 and records itself: version, file name, `public.v_trip_delay`, login | 7.03, 7.03a, 7.03b |
| V003 a second time is refused ("Version 3 is already applied") and adds no second row | 7.02c |
| After V002 and V003 the 34 tables still match the baseline | 7.08 |
| U003 removes the view and is recorded; U002 is refused while version 3 is applied | 7.37, 9.5b to 9.5d |
| U002 runs when nothing later was ever recorded, and V002 can be applied again | 9.2 to 9.5 |
| U002 refuses once a later migration has been recorded, because dropping the column would delete what was recorded | 9.5e |
| No two files share a version; names inside files equal file names; every undo has its forward file | file check L4 to L9 |

Every migration file now uses the helper functions (file check L10).

## History queries are read-only

| Check | Result |
|---|---|
| Queries A to E run on the plain version 1 schema, before version 2 | 1.6 |
| Queries A to E run as a read-only team member | 8.8 |
| Queries A to E, Neon checks N1 to N4, T01, T03 and T04 run in a session where PostgreSQL forbids every write | 8.9a, 8.9b, 8.9c |
| Control: that same kind of session refuses a `CREATE TABLE` | 8.9d |
| Each query and check file is one statement starting with SELECT or WITH | 8.9e |

## The 27 required test areas

| # | Area | Covered by |
|---|---|---|
| 1 | Fresh baseline installation | 1.1, 2.03 to 2.10 |
| 2 | All 34 tables created | 1.2, 1.8, 2.11, T01 row 1 |
| 3 | Table dependency order | 2.05, 2.10, 3.1 |
| 4 | Primary keys | T02 N01 to N03, T01 row 3 |
| 5 | Foreign keys | T02 N06 to N10, T01 row 4 |
| 6 | Composite keys | T02 N02, N03 |
| 7 | NOT NULL | T02 N11, N12 |
| 8 | UNIQUE | T02 N04, N05, T01 row 6 |
| 9 | CHECK | T02 N13 to N30, T01 row 5 |
| 10 | Valid inserts | T02 V01 to V04 |
| 11 | Invalid inserts | T02 N01 to N32 |
| 12 | Migration execution order | 7.02a, 7.06, 7.17, T05 W03 |
| 13 | Duplicate migration detection | 7.02c, 7.07, 7.15, 7.16, T05 W12 to W14 |
| 14 | Concurrent migration attempts | 7.25, 7.26, 7.27 |
| 15 | Migration user tracking | 7.11, 7.29, 7.33, T05 W07 |
| 16 | Timestamp tracking | 7.12, T05 W08, T03 rows 6 and 7 |
| 17 | Description tracking | 7.13, T05 W09 |
| 18 | File name tracking | 7.13, 7.18, 7.19, file check L8 |
| 19 | Version tracking | 7.13, 7.19, file check L9 |
| 20 | Successful history recording | 7.10 to 7.14 |
| 21 | Failed migration rollback | 7.20, 7.21, 7.23 to 7.23e, T05 W05, W06, W21 |
| 22 | No false success records | 2.09, 7.24, 8.12 |
| 23 | Undo scripts | 3.1 to 3.6, 7.30 to 7.37, 9.2 to 9.5, T05 W15 to W20 |
| 24 | PostGIS compatibility | 6.1 to 6.13 simulated; 6.14 skipped |
| 25 | Consistency with Ying's baseline | 5.1, 5.2, 6.9 |
| 26 | Compatibility with existing incremental versions | 7.02 to 7.08, 9.1 to 9.5f |
| 27 | Teammate read-only access | 8.1 to 8.9e |

## PostGIS compatibility, in detail

How it was tested without PostGIS: the test creates a table called `spatial_ref_sys` and makes it a member of an installed extension, which is how PostgreSQL marks PostGIS's table, and also creates `schema_migrations`.

- Ying's original baseline stops there (6.1) and rolls back cleanly (6.2). Known issue, fix proposed.
- With the proposed fix it runs (6.4), the extension's table is untouched (6.6), and the schema it builds is identical to the original's (6.9).
- The per-table baseline runs there as it is (6.10 to 6.12), and still refuses a real leftover table (6.13).

What this does not prove: that a PostGIS distance function gives the right number. That is `T04`, and it has to be run where PostGIS is installed.

## Not executed

| Item | Why | How to close it |
|---|---|---|
| Anything on Neon `dev` or production | No connection was made, on purpose | After team approval, follow `src/database/migrations/neon_dev_checks/README.md` |
| `T04` with real PostGIS | PostGIS is not installed on the test computer | Step 7 of that README |
| Running files through pgAdmin's Query Tool | The tests used `psql` | "Practice on your own laptop first" in the pgAdmin guide |
| Whether the live Neon tables still match the baseline | Could not be read | `T01` row 11 |
| Whether versions 2 and 3 are free on Neon (expected: yes) | Could not be read | `N2_migration_versions.sql` |

## Conclusion

The migration system is ready for team review. It has not been verified on Neon, so it is not yet confirmed for the shared database.
