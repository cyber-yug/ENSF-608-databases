# Migrations

## Overview

This folder holds every change made to the ITPMS database after the baseline (the initial 34 tables). Each change is a numbered SQL file that records itself in a log table when it runs. This gives the team two things:

- **Traceability:** for every change, the database records who applied it, when, what it changed and which objects it touched.
- **Reproducibility:** any copy of the database can be brought to the same state by running the same files in the same order.

To build a database from scratch, see [How to build the database](../../../README.md#how-to-build-the-database) in the root README.

## What a migration is

A database keeps changing after its tables are first created: a column is renamed, a rule is added, a wrong value in a lookup table is corrected. If each team member makes such changes by hand, three problems follow:

- nobody can tell who changed what, or when
- the team's databases (local copies and the shared Neon database) drift apart
- the database cannot be rebuilt from scratch, because the changes exist only in the databases, not in files

A **migration** is a small, numbered SQL file that makes one change and is kept in the repository. Running the files in number order always produces the same database. Migrations work much like Git commits:

| Git | Database |
|---|---|
| the first commit | the baseline: the 34 tables (version 1) |
| each later commit | one migration file (`V002`, `V003`, ...) |
| `git log` | the log table `meta.schema_history` |
| `git revert` | an undo file (`U002`, `U003`, ...) |

There are two kinds of migration:

| Kind | What it changes | Example in this folder |
|---|---|---|
| **Schema migration** | the structure: tables, columns, views, constraints | `V004` renames tables and columns and makes columns NOT NULL |
| **Data migration** | the rows of a table, when every copy of the database needs the same correction | `V006` corrects two rows of the lookup table `transport_mode` |

A data migration is not the same as loading sample data. The sample data (the seed, in `src/database/seed`) is loaded once into an empty database. A data migration corrects data that already exists, and it is logged like any other migration.

## Folder contents

| File or folder | Purpose |
|---|---|
| `TEMPLATE.sql` | Starting point for a new migration |
| `TEMPLATE_UNDO.sql` | Starting point for its undo file |
| `V002__add_migration_helpers.sql` | Version 2. Adds the helper functions that make every later migration record itself in the log. |
| `V003__add_trip_delay_view.sql` | Version 3. Adds the view `v_trip_delay` (the delay of a trip in minutes). |
| `V004__correct_names_and_nullability.sql` | Version 4. Corrects reviewed table and column names, and makes required columns NOT NULL. |
| `V005__worker_optional_proposal_description_required.sql` | Version 5. A maintenance order may have no worker while it is Open or Cancelled; proposal description and inspection overall condition become required. |
| `V006__correct_transport_mode_capacity_class.sql` | Version 6. Data migration: sets `transport_mode.capacity_class` to Low for BRT and High for Ferry (SDG 11.2.1 and the logical model). |
| `V007__add_derived_attribute_views.sql` | Version 7. Adds seven views, one per entity, that calculate the derived attributes of the logical model when they are read (population, access threshold, accessibility, origin, walking distance, population coverage). |
| `U002__...` to `U007__...` | The undo file of each version, with the same name |
| `neon_dev_checks/` | Read-only checks for the shared Neon database, with their own README |

## Working with the shared Neon database

The Neon database already contains the baseline and the migrations applied so far.

- Do not create a database there and do not run the baseline there.
- Before changing anything, run the read-only checks in `neon_dev_checks/`: they show the connected user, the applied versions, whether the 34 tables exist and whether PostGIS is installed. Each check is a single `SELECT` and changes nothing.
- Run a migration on Neon only after it has worked on a local database and the team has agreed.

## Adding a migration

1. Find the next version number on the shared database:

```sql
   SELECT coalesce(max(version), 0) + 1 AS next_version
   FROM (SELECT DISTINCT version FROM meta.schema_history) v
   WHERE meta.migration_in_force(version);
```

2. Tell the team which number you are taking.
3. Copy `TEMPLATE.sql` and name it `V###__short_name.sql` (see [File naming](#file-naming)).
4. Enter the version number and file name in the two helper calls, write the change, and fill in the description and the affected objects.
5. Copy `TEMPLATE_UNDO.sql` to `U###__short_name.sql` and write the opposite change.
6. Run the `V` file on a local database. Its log row must appear at the top of the result.
7. Push both files to GitHub and ask a teammate to review them.
8. When the team agrees, run the `V` file once on Neon and check the log again.

## Running a migration safely

Always run the **whole** file:

1. Click once in the editor so that no text is selected.
2. Use **Execute script** (F5). Do not use **Execute query at cursor**: it runs only the statement under the cursor.
3. Check the result: the newest log rows are shown, and the new row must be on top. If it is not, the migration was not saved.

If only part of a file runs, the helpers protect the database in most cases:

| What is executed | Result |
|---|---|
| The whole file | The change and its log row are saved together. |
| A part with `start_migration` but without `finish_migration` | The COMMIT is refused ("was started but not finished"). Nothing is saved. |
| A part with `finish_migration` but without `start_migration` | Refused ("was not called in this transaction"). Nothing is saved. |
| From `BEGIN` to somewhere before `COMMIT` | Nothing is saved yet and the transaction stays open. Run `ROLLBACK;`, then run the whole file. |
| Only the change itself, without any helper call | **The change is applied but not recorded.** This is a manual change. |

The last case cannot be detected by the helpers, because they never run. See [Rules and limitations](#rules-and-limitations).

## How migrations are recorded

Every migration file has this shape:

```sql
BEGIN;
SELECT meta.start_migration(###, 'V###__short_name.sql');

-- the change

SELECT meta.finish_migration(###, 'V###__short_name.sql',
       'What this migration changes',
       'public.table_name');
COMMIT;
```

No migration writes its own `INSERT` into the log; the helper functions do it.

**`meta.start_migration`** runs before the change. It stops the file if:

- the version is already applied, so nothing runs twice
- an earlier version is missing, so migrations run in order
- the file name does not follow the naming rule, or its number does not match the version

It also takes a lock, so when two people run a migration at the same time, the second waits for the first. It leaves a marker row in `meta.migration_in_progress`.

**`meta.finish_migration`** runs after the change. It removes the marker and writes one row to `meta.schema_history`:

| Question | Source |
|---|---|
| Who ran it | `session_user`, the login of the connection |
| When | the database clock |
| What changed | the description in the file |
| Where | the affected objects in the file, for example `public.trip` |
| Which migration | the version number and the file name |

The change and its log row are in the same transaction: either both are saved at `COMMIT`, or neither is. At `COMMIT` the database also checks that the marker was removed; if it was not, the whole transaction is undone. A failed migration therefore leaves no log row.

`session_user` is used instead of `current_user` because `current_user` changes after `SET ROLE`, while `session_user` always shows the login that connected.

**Pushing a file to GitHub does not run it.** A log row appears only when someone runs the file against a database.

### Columns of `meta.schema_history`

| Column | Filled by | Content |
|---|---|---|
| `installed_rank` | automatic | running number |
| `version` | the file | version number |
| `description` | the file | what changed |
| `type` | the file | `BASELINE`, `SQL` or `UNDO` |
| `script` | the file | file name |
| `notes` | the file | optional remark |
| `affected_objects` | the file | objects created or changed (empty for the baseline row) |
| `installed_by` | automatic | login that ran the file |
| `installed_on` | automatic | date and time, in the session's time zone (no time zone stored) |
| `execution_time_ms` | automatic | duration |
| `success` | automatic | always `true`; a failed file is rolled back and leaves no row |

The baseline is a single version and has one row (version 1).

### Viewing the history

```sql
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC;
```

`version_in_force` is `true` when a version has been applied more often than it has been undone.

## Undo files

- An undo file reverses its `V` file. `start_migration(..., 'UNDO')` stops it if the version is not applied, or if a later version is still applied, so undos run in reverse order.
- `finish_migration(..., 'UNDO')` writes a row of type `UNDO`. Earlier rows are never changed or deleted.
- State at the top of the undo file what will be lost. If it would delete data, add a check that stops it.
- Do not add `CASCADE` to get past an error; the error shows that another object still depends on the one being removed.
- Run an undo on Neon only when the team has agreed.
- The baseline (version 1) cannot be undone.

What an undo can restore:

| Change | Undo | What is lost |
|---|---|---|
| view, function, index, constraint | drop it | nothing; it can be created again |
| new column | drop the column | the values stored in it |
| new table | drop the table | its rows |
| changed values | set the old values again, if they are known (as in `U006`) | nothing, if the old values are known; otherwise a backup or a Neon branch restore is needed |
| deleted rows | no safe undo | needs a backup or a Neon branch restore |

## File naming

A file name is: a letter, a three-digit version number, **two** underscores, and a short name in lowercase letters, digits and single underscores.

- `V###__short_name.sql`: the forward file of a version
- `U###__short_name.sql`: its undo file, with the same number and name

The file name written inside the file must match the file's own name; `start_migration` checks the pattern and the number.

## Permissions

These are the grants a login needs. Replace `some_login` with the role name.

To read the history:

```sql
GRANT USAGE ON SCHEMA meta TO some_login;
GRANT SELECT ON meta.schema_history, meta.v_migration_history TO some_login;
```

To run migrations, additionally:

```sql
GRANT INSERT ON meta.schema_history TO some_login;
GRANT SELECT, INSERT, DELETE ON meta.migration_in_progress TO some_login;
```

The login must also be allowed to change the objects in the migration. In PostgreSQL only the owner of a table can alter it, so the login must own the tables or be a member of the owning role.

No role except the owner receives `UPDATE` or `DELETE` on the log, which keeps it append-only.

## Rules and limitations

**Rules**

1. Never change tables directly on Neon; write a migration for the change.
2. Tell the team which version number you are taking before you start.
3. Run every migration on a local database first, and fix it until it runs without errors.
4. Push the files to GitHub before running them on Neon.
5. Run a migration on Neon only after the team has agreed, and check which connection the query tab uses before pressing run.
6. Never edit a file that has already run on Neon. Fix it with a new migration.
7. Keep one change per file.
8. Do not run `DROP`, `TRUNCATE` or `DELETE` on Neon outside a reviewed migration.

**Limitation**

The log only records changes made through migration files. A change made by hand (for example in pgAdmin) is not recorded anywhere, and the rest of the team cannot see it. Detecting such changes would require audit triggers, which are not part of this project.
 