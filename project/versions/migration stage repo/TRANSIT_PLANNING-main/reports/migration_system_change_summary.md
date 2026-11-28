# Migration system: change summary

Date: 2026-11-12, final. Prepared for ENSF 608 Group 12 by Yug Patel.

Everything listed here is on a local copy of the repository. Nothing was committed, pushed, or run on Neon. No teammate's file is changed.

The local folder is a downloaded copy of the repository, not a git clone, so there is no `git diff` to show. The lists below were made from the files themselves. Paths are relative to the repository root.

## 1. What changed, in one paragraph

Migration file names follow one format (`V###__name.sql`). The baseline also exists as one file per table, with undo files. A new migration, version 2, makes every later migration record itself: who ran it, when, what it changed and where, in the same transaction as the change, with protection against running twice and against saving a half-run migration. There is a template for future migrations, a worked example, five read-only history queries, four read-only checks for Neon `dev`, and a test script that checks all of it on a private test server. Three fixes to Ying's files are written up as a proposal and a patch, not applied.

## 2. File name report

| Original name | Corrected name | Already applied on Neon? | References updated | Open conflict |
|---|---|---|---|---|
| `migrations/V002_add_trip_delay_view.sql` | `migrations/V003__add_trip_delay_view.sql` | No (Yug: never run on Neon, never pushed) | READMEs, guide, tests | None. Renumbered to 3 and rewritten to use the helper functions, so it no longer writes its own INSERT. The view it creates is the same. |
| `migrations/U002_add_trip_delay_view.sql` | `migrations/U003__add_trip_delay_view.sql` | No | READMEs, guide, tests | None, same reason. |
| `migrations/TEMPLATE.sql` (logged `V000_short_name.sql`) | same file, uses `V000__short_name.sql` | Not applicable | README | None |
| `migrations/baseline/B000_...`, `B001_...` to `B034_...`, `B999_...` (36 files) | `B000__...`, `B001__...` to `B034__...`, `B999__...` | No, never run on Neon | header comments, error messages, READMEs, tests | None |
| `migrations/baseline/undo/UB001_...` to `UB034_...` (34 files) | `UB001__...` to `UB034__...` | No | same | None |

Test files keep their names (`T01_...` to `T05_...`). They are not migrations and are never written to the log.

Versions in use: 1 (baseline), 2 (`V002`, the helpers), 3 (`V003`, the trip delay view). Number 4 appears only in `migrations/examples/`, which is a demonstration and not a team version. No two files share a version, and every undo file has its forward file (file check L4 to L7).

## 3. Files added

| Path | Purpose |
|---|---|
| `src/database/migrations/baseline/` (36 SQL files, `undo/` with 34, `README.md`) | Version 1, one file per table |
| `src/database/migrations/V002__add_migration_helpers.sql` | Version 2: column `affected_objects`, marker table `meta.migration_in_progress` with its commit-time check, functions `meta.migration_in_force`, `meta.start_migration`, `meta.finish_migration`, view `meta.v_migration_history` |
| `src/database/migrations/U002__add_migration_helpers.sql` | Undo of version 2 |
| `src/database/migrations/TEMPLATE_UNDO.sql` | Template for an undo file |
| `src/database/migrations/examples/V004__example_add_trip_cancellation_reason.sql`, `U004__...` | Worked example of the template and its undo (local practice only) |
| `src/database/migrations/history_queries/A_...` to `E_...` (5 files) | Read-only views of the log |
| `src/database/migrations/neon_dev_checks/N1_...` to `N4_...`, `README.md` | Read-only checks for the real Neon `dev` database |
| `tests/baseline_migrations/T01_...` to `T05_...` (5 files) | SQL tests |
| `tests/baseline_migrations/check_migration_files.sh` | Checks file names and pairs on disk, no database needed |
| `tests/baseline_migrations/run_local_tests.sh` | Runs everything on a private temporary server |
| `reports/baseline_migration_verification.md` | Test results |
| `reports/schema_differences.md` | Logical model, normalization report and tables compared |
| `reports/proposed_fixes_for_ying.md`, `reports/proposed_schema_fixes.patch` | The three proposed fixes, as a review document and a patch |
| `reports/migration_system_change_summary.md` | This file |
| `docs/pgadmin_migration_guide.md` | Step-by-step guide |

## 4. Files renamed or modified

| Path | Owner | What changed |
|---|---|---|
| `src/database/migrations/V003__add_trip_delay_view.sql` | Yug | Was `V002_add_trip_delay_view.sql`. Now version 3, and it records itself with the helper functions. Same view. |
| `src/database/migrations/U003__add_trip_delay_view.sql` | Yug | Was `U002_add_trip_delay_view.sql`. Now version 3, uses the helper functions. |
| `src/database/migrations/README.md` | Yug | Rewritten. |
| `src/database/migrations/TEMPLATE.sql` | Yug | Uses the helper functions; no hand-written INSERT. |

Not changed: everything in `src/database/schema/` (Ying's three files are her originals again), the four documents in `docs/` (`.docx`, `.drawio`), and the top-level `README.md`.

## 5. What needs team approval, and what needs Neon

### Needs a teammate's approval

| # | Item | Who |
|---|---|---|
| 1 | **Three proposed fixes to `src/database/schema/`.** Written up in `reports/proposed_fixes_for_ying.md`. Only the first one affects behaviour: the single-file baseline stops when PostGIS's table is present. | Ying |
| 2 | **Version 2 itself.** It adds a column to the team's log table and adds a table, a trigger, three functions and a view in schema `meta`. Nothing in `public` changes, but it is a change to a shared object and should be reviewed like any migration. | Team |
| 3 | **Who may run migrations on Neon.** A login needs INSERT on the log, access to the marker table, and must own the tables it changes or be a member of the role that owns them. No grant was applied. The grants are written out in `migrations/README.md`. | Database owner (Gautam) |
| 4 | **Two tracking tables.** `public.schema_migrations` and `meta.schema_history`. The scripts ignore the first. The team should decide whether to keep it. | Gautam, Ying |
| 5 | **The example migration** adds a column that is not in the approved schema. It has a safety latch and lives in `examples/`. The team may prefer not to keep it in the repository. | Team |
| 6 | **Mismatches between the documents and the tables** (two table names, one column name, about 16 required-or-optional columns), listed in `reports/schema_differences.md`. | Team |
| 7 | **`installed_on` has no time zone.** If the team wants one, it is a small future migration. | Team |

### Needs read access to Neon dev (after approval)

All of these are answered by the read-only files in `src/database/migrations/neon_dev_checks/`.

| # | Question | File |
|---|---|---|
| 8 | Does `meta.schema_history` exist on Neon with the version 1 row? `V002` refuses to run without the table. | `N1_connection.sql`, `N2_migration_versions.sql` |
| 9 | Are versions 2 and 3 free? Yug expects yes, because none of this work was run there. If not, the files need the next free numbers, in the file name and inside the file. | `N2_migration_versions.sql` |
| 10 | Are the 34 tables there, and do they still match the baseline? | `N3_application_tables.sql`, `T01` |
| 11 | Is PostGIS installed, and does a distance calculation work? | `N4_postgis.sql`, `T04` |
| 12 | Is the log consistent? | `T03` |

### Other open points

| # | Item |
|---|---|
| 13 | pgAdmin was not used for the tests; they ran with `psql`. Yug should run the example once in pgAdmin by following the guide. |
| 14 | A statement run on its own, outside a migration file, is applied and not recorded. This is by design until the auditing phase. |
| 15 | `ITPMS_Pending_Notes.md` was not in the local copy, so it was not considered. |
| 16 | The local folder is not a git clone. The changes have to be copied into a clone, or uploaded in the browser, to become a pull request. |
| 17 | Ying's three files were restored from the text of the originals and have their original sizes. She should compare them once with her own copy. |

Automatic auditing of manual changes was not started, as agreed.
