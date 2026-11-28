# Migrations

Written by Yug Patel, Group 12. Last updated 2026-11-13.

This folder is how we build the ITPMS database and how we change it afterwards.

We are doing this so everyone in the team can check who changed what in the database and when. Also anyone can build the same database again just by running the files from this repo.

## What a migration is

When I started this task I did not know what a migration was, so I am writing it down the way I understood it.

A database is not finished after the tables are created. Later we will need a new column, a new view or a changed rule. If each of us makes those changes by hand in pgAdmin, three problems come up:

- nobody knows who changed what, or when
- my local database and the Neon database slowly become different
- we cannot build the same database again from zero, because the changes are not written down anywhere

A **migration** solves this. It is a small numbered SQL file that makes exactly one change to the structure of the database. Think of it like Git commits, but for the database:

| Git | Our database |
|---|---|
| first commit | the baseline: the 34 tables (version 1) |
| every later commit | one migration file (`V002`, `V003`, ...) |
| `git log` | the table `meta.schema_history` |
| `git revert` | the undo file (`U002`, `U003`, ...) |

So the structure of the database at any time is the baseline plus all migration files, run in number order. The log table tells us which of them were run in a database, by whom and when.

One thing confused me at first. This is a **schema** migration: it changes the structure (tables, columns, views, rules). It does not move or load data. Filling the tables with rows is data population, which is a separate task.

What I did for this task, in short:

1. Split the baseline into one file per table, each with an undo file (`baseline/`).
2. Wrote version 2, which makes every later migration record itself in the log: who, when, what and where.
3. Wrote version 3, the view `v_trip_delay`, as the first real migration that uses it.
4. Made a template so the next migration is a copy and three edits.
5. Wrote tests that build everything on a temporary local server and check it.

Everything here is plain PostgreSQL (SQL and PL/pgSQL) and is run from pgAdmin 4. We don't use JavaScript, Node.js or Sequelize. We only keep the same simple idea those tools have:

- a **forward** file applies a change
- an **undo** file reverses it
- a **log table** remembers what was run

## What is in this folder

| File or folder | What it is for |
|---|---|
| `README.md` | this file |
| `TEMPLATE.sql` | copy this to start a new migration |
| `TEMPLATE_UNDO.sql` | copy this to write its undo file |
| `V002__add_migration_helpers.sql` | version 2. Makes the log fill itself in (explained below). |
| `U002__add_migration_helpers.sql` | the undo of version 2 |
| `V003__add_trip_delay_view.sql` | version 3. Adds the view `v_trip_delay` (delay of a trip in minutes). |
| `U003__add_trip_delay_view.sql` | the undo of version 3 |
| `V004__correct_names_and_nullability.sql` | version 4. Corrects reviewed table/column names and nullability. |
| `U004__correct_names_and_nullability.sql` | the undo of version 4 |
| `V005__worker_optional_proposal_description_required.sql` | version 5. Worker optional while an order is Open or Cancelled; proposal description and inspection overall_condition required. |
| `U005__worker_optional_proposal_description_required.sql` | the undo of version 5 |
| `V006__add_postgis_locations.sql` | version 6. Adds PostGIS and a generated `location` column on stop and community, for queries Q01 and Q02. |
| `U006__add_postgis_locations.sql` | the undo of version 6 (keeps the PostGIS extension) |
| `baseline/` | version 1 (the 34 tables), one file per table, with an undo file for each. It has its own README. |
| `examples/` | one worked example made from the template, with its undo. For practice on a local database only. |
| `history_queries/` | five read-only queries to look at the log |
| `neon_dev_checks/` | four read-only checks for the real Neon `dev` database, with their own README |

## Three situations, and what to do in each

**A. A fresh local test database**

1. Create an empty database called `neondb` on your own PostgreSQL 18, in pgAdmin: right-click Databases > Create > Database. The name must be `neondb` because the scripts check it. Don't use `schema/00_create_database.sql` for this yet: it creates a database with another name (a fix is proposed to Ying, see `reports/proposed_fixes_for_ying.md`).
2. Build version 1 in one of two ways, not both:
   - quick: run `schema/baseline_from_sqlserver.sql`
   - step by step: run `baseline/B000`, then `B001` to `B034` in order, then `B999`
3. Run the `V` files from this folder in number order: `V002`, `V003`, `V004`, and later migrations in order.

**B. The existing Neon `dev` database**

The 34 tables are already there. Don't create a database, don't run the baseline and don't run anything from `baseline/`. Only look. The folder `neon_dev_checks/` has the exact files and the order to run them in: who am I connected as, which versions are applied, are the 34 tables there, is PostGIS installed.

Every one of those files is a single SELECT. Production is not touched at all.

**C. A future change to the database**

Make a new numbered `V` file from `TEMPLATE.sql`, test it locally, push it to GitHub, and then run it once on Neon `dev` when the team agreed. The log row is written by the file itself. The steps are below.

## How the log fills itself in

Every migration file after the baseline has this shape:

```sql
BEGIN;
SELECT meta.start_migration(4, 'V004__short_name.sql');

-- the change

SELECT meta.finish_migration(4, 'V004__short_name.sql',
       'What this migration changes',
       'public.table_name');
COMMIT;
```

You run the whole file in pgAdmin and that is all. You do not write an INSERT into the log.

`meta.start_migration` runs before the change. It stops the file if:

- this version was already applied (so nothing runs twice),
- an earlier version is missing (migrations run in order),
- the file name does not look like `V004__name.sql` or its number is not the version.

It also takes a lock, so if two of us run a migration at the same moment, the second one waits for the first.

`meta.finish_migration` runs after the change and writes one row to `meta.schema_history`:

| Question | Where it comes from |
|---|---|
| WHO ran it | `session_user`, the login you are connected with. Nobody types a name. |
| WHEN | the database clock, filled in by the column default |
| WHAT changed | the description in the file |
| WHERE | the affected objects in the file, for example `public.trip` |
| WHICH migration | the version number and the file name |

The change and the log row are in the same transaction. So either both are saved at `COMMIT`, or, if anything fails, neither is. A failed migration leaves no row.

**Putting a file on GitHub does not run it.** A row appears in the log only when someone runs the whole file against that database.

## Run the whole file, with nothing selected

In pgAdmin, if some text is selected when you press run, only the selected text is executed. With a migration that is dangerous, so there are two protections and one limit.

| What gets executed | What happens |
|---|---|
| The whole file | The change and its log row are saved together. |
| A part with `start_migration` but without `finish_migration` | The database refuses the COMMIT with "was started but not finished". The change is undone. Nothing is saved. |
| A part with `finish_migration` but without `start_migration` | Refused with "was not called in this transaction". Nothing is saved. |
| From `BEGIN` to somewhere before `COMMIT` | Nothing is saved yet and the transaction stays open. Run `ROLLBACK;` and start again with the whole file. |
| Only the change itself, with no helper call at all | **The change is applied and NOT recorded.** This is a manual change. |

How the second row works: `start_migration` leaves a marker row in a small table, `meta.migration_in_progress`, and `finish_migration` takes it out. At COMMIT the database checks that the marker is gone. If it is still there, the COMMIT fails, and a failed COMMIT undoes everything in the transaction.

The last row is the limit. If someone copies one `ALTER TABLE` out of a file and runs just that, the helpers never run, so they cannot notice. No migration system can stop that. It is the same as changing the table by hand, and catching it is the job of the auditing we plan for a later phase.

So when you run a migration:

1. Click once in the editor so that no text is highlighted.
2. Press the play button (F5).
3. Look at the result. The newest log rows are shown, and your row must be on top. If it is not there, the migration was not saved.

I use `session_user` and not `current_user` because `current_user` changes if someone does `SET ROLE` to borrow the rights of another role. `session_user` stays the login of the person.

## File names

Format: a letter, a 3 digit version number, **two** underscores, then a short name in small letters.

- `V004__add_route_number_unique.sql` - forward file of version 4
- `U004__add_route_number_unique.sql` - its undo file, same number and same name
- `B001__create_app_user.sql` and `UB001__create_app_user.sql` - the baseline files in `baseline/`. They use other letters so their numbers are never mixed up with a version number.

The name written inside the file must be the file's own name. `start_migration` checks the pattern and the number, and `tests/baseline_migrations/check_migration_files.sh` checks all files on disk.

No migration file writes its own INSERT into the log. My first version of the trip delay view did (it was version 2 then). It had never been run on Neon or pushed to GitHub, so I put the helpers first as version 2 and rewrote the view as version 3 with the helpers, like every later migration.

## Steps to add a migration

1. Check the next free version number on Neon:

   ```sql
   SELECT max(version) + 1 AS next_version FROM meta.schema_history;
   ```

2. Message the group that you are taking that number.
3. Copy `TEMPLATE.sql` and rename it, for example `V004__add_route_number_unique.sql`.
4. Put your number and file name in the two helper calls, write your change, and fill in the description and the affected objects.
5. Copy `TEMPLATE_UNDO.sql` the same way and write the opposite change.
6. Run the `V` file on your local database. The last thing you see is the newest rows of the log, with your row on top.
7. Run `bash tests/baseline_migrations/check_migration_files.sh` to check the names.
8. Push the files to GitHub and let a teammate read them.
9. When the team agreed, run the same `V` file one time on Neon `dev` and check the log again.

`examples/V004__example_add_trip_cancellation_reason.sql` is a finished example of steps 3 to 5.

## Undo files

- In the undo file, `start_migration(..., 'UNDO')` stops the file if the version is not applied, or if a later version is still applied. So undo goes in reverse order.
- `finish_migration(..., 'UNDO')` writes a row of type `UNDO`. The old rows stay. The log is never edited.
- An undo usually deletes something. Write at the top of the file what is lost. If it would delete data, add a check that stops it, like the example does.
- Don't write `CASCADE` just to get rid of an error. The error is telling you that something else still needs that object.
- Never run an undo file on Neon unless the team agreed.
- The baseline (version 1) cannot be undone with a `U` file.

What an undo can and cannot bring back:

| Change | Undo | What is lost |
|---|---|---|
| view, function, index, constraint | drop it | nothing, it can be created again |
| new column | drop the column | the values stored in that column |
| new table | drop the table | the rows of that table |
| changed or deleted data | no safe undo | needs a backup or a Neon branch restore |

## What is recorded in meta.schema_history

| Column | Who fills it | What it holds |
|---|---|---|
| `installed_rank` | automatic | running number |
| `version` | the file | version number |
| `description` | the file | what changed |
| `type` | the file | `BASELINE`, `SQL` or `UNDO` |
| `script` | the file | file name |
| `notes` | the file | extra remark, can be empty |
| `affected_objects` | the file | objects that were created or changed (new in version 2, empty for the baseline row) |
| `installed_by` | automatic | login that ran the file |
| `installed_on` | automatic | date and time it ran |
| `execution_time_ms` | automatic | how long it took |
| `success` | automatic | always `true`. A failed file is rolled back, so it has no row. |

The baseline is one version, so it has one row (version 1), no matter if it was built from the single file or from the 34 files.

`installed_on` has no time zone. It is the time in the time zone of the database session. Something for us to decide later is whether we want a column with a time zone.

## Looking at the history

The files in `history_queries/` only read, so anyone with read access can run them, also on Neon.

| File | Shows |
|---|---|
| `A_all_migrations.sql` | every row, oldest first |
| `B_latest_migrations.sql` | the 10 newest applied migrations, newest first |
| `C_migrations_by_user.sql` | what one login has run (change the name in the file) |
| `D_migration_by_version.sql` | if one version is applied, undone or not applied (change the number in the file) |
| `E_files_the_log_expects.sql` | which files the log says should be in this folder |

After version 2 there is also a view:

```sql
SELECT version_label, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC;
```

A `V` file that is in this folder but not in the result of query E was written but not applied to that database yet.

## Permissions

I did not change any permission on Neon. This is what the database owner would need to grant. Replace the role names.

To read the history:

```sql
GRANT USAGE ON SCHEMA meta TO some_login;
GRANT SELECT ON meta.schema_history, meta.v_migration_history TO some_login;
```

To run migrations, a login also needs:

```sql
GRANT INSERT ON meta.schema_history TO some_login;
GRANT SELECT, INSERT, DELETE ON meta.migration_in_progress TO some_login;
```

and it must be allowed to change the object itself. In PostgreSQL only the owner of a table can alter it, so the login has to be the owner or a member of the role that owns the tables.

Nobody except the owner gets UPDATE or DELETE on the log. That keeps it append-only. I tested these grants locally with test roles: a reader can read but cannot insert, update, delete or record a migration.

## What this does not do

The log only knows about changes that go through a migration file. If someone changes a table by hand in pgAdmin, PostgreSQL does not write anything to `meta.schema_history`, and the rest of us won't know. Catching manual changes needs audit triggers. That is planned for a later sprint and is not part of this work.

## Rules we follow

1. Don't change tables directly on Neon. Make a file here for it.
2. Before you start, tell the group which version number you are taking.
3. Run your file on your local PostgreSQL first and fix it until there is no error.
4. Push the file to GitHub before you run it on Neon.
5. If a file was already run on Neon, don't edit it. Make a new file with the next number to fix it.
6. Keep one change in one file.
7. Never run anything from `baseline/` or `examples/` on Neon.
8. Production stays untouched. We only work on the `dev` branch.

## Tests

Everything is in `tests/baseline_migrations/`.

- `bash tests/baseline_migrations/run_local_tests.sh` builds a private test server on your computer, runs all migrations and all tests on it, and removes it again. It does not connect to Neon or to your own PostgreSQL.
- `bash tests/baseline_migrations/check_migration_files.sh` checks the file names. It needs no database.
- `T01` to `T05` are SQL files you can open in pgAdmin. The top of each file says where it is safe to run.

The results of the last run are in `reports/baseline_migration_verification.md`.

## Be careful on Neon

- Before you press run, look at which connection the query tab is using. Only run a file on Neon after it worked locally.
- Don't run `DROP`, `TRUNCATE` or `DELETE` on Neon unless it is inside a migration file that the team has checked.
- Before running a migration on Neon, run `neon_dev_checks/N2_migration_versions.sql` and check that the version is the next free number. Version 4 is used by `V004__correct_names_and_nullability.sql`; if it is already taken, coordinate and renumber the migration before running it.
