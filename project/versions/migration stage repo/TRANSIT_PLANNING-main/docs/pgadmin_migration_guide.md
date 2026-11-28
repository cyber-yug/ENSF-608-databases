# pgAdmin 4 guide: working with the ITPMS migrations

Written by Yug Patel, Group 12. Last updated 2026-11-12.

This guide is for a team member who knows basic SQL and has not worked with migrations before.

Three words first:

- **Baseline**: the script that created the 34 tables. It is version 1.
- **Migration**: a numbered SQL file that makes one change after the baseline (`V002`, `V003`, ...).
- **Log**: the table `meta.schema_history`. One row is added each time a migration is run.

And one rule that matters more than all the others: **look at the connection name before you press run.**

Nothing in this guide was run on Neon while it was written. Steps that mention Neon describe what to do once the team has agreed.

## 1. Open pgAdmin 4

1. Start pgAdmin 4 from your applications.
2. If it asks for the master password, type the one you chose when you installed pgAdmin.
3. The **Object Explorer** on the left shows your servers. If the panel is hidden, click the top icon in the narrow strip on the far left.

## 2. Check the Neon dev connection

Your local practice database and the shared Neon database are both called `neondb`, so the database name does not tell you where you are. The connection does.

1. In the Object Explorer, right-click the Neon server and choose **Properties**.
2. Open the **Connection** tab and read **Host name/address**.
3. Compare it with the host shown for the **dev** branch in the Neon console. Every Neon branch has its own host name, so this is how you know it is `dev` and not production.
4. In a query tab you can also run:

   ```sql
   SELECT current_database() AS database, session_user AS login, version();
   ```

The title of every query tab reads `database/login@server`. `neondb/postgres@PostgreSQL 18` is your laptop. `neondb/<your login>@<your Neon server>` is the shared database.

## 3. Find neondb

Open **Servers > (the server) > Databases > neondb**. On Neon there is only this one database for the project. On your laptop there may be others; the practice copy is also called `neondb`.

## 4. Find the public schema

Open **neondb > Schemas > public > Tables**. These are the 34 application tables. On Neon the count can be 35 or 36, because PostGIS keeps its own table `spatial_ref_sys` there and the older `schema_migrations` table may also be there. Those two are not ours.

If something you expect is missing, right-click **Tables** and choose **Refresh**.

## 5. Find the meta schema

Open **neondb > Schemas > meta**. It holds everything about migrations and nothing about transit:

- **Tables > schema_history**: the log
- **Tables > migration_in_progress**: a marker used while a migration runs; it is empty the rest of the time (after version 2)
- **Views > v_migration_history**: the log with friendlier column names (after version 2)
- **Functions**: `start_migration`, `finish_migration`, `migration_in_force` (after version 2)

## 6. Look at meta.schema_history

Right-click **schema_history > View/Edit Data > All Rows**. Or, better, open a query tab and run a file from `src/database/migrations/history_queries/`, for example `A_all_migrations.sql`. These files only read.

Do not type into the grid and save. The log is only written by migration files.

## 7. Open a migration file

1. Click the database you want to work on.
2. Open **Tools > Query Tool**.
3. Check the tab title (section 2).
4. Click the folder icon (**Open File**) and pick the file.

## 8. Review a migration before running it

Read it from top to bottom and check five things:

1. The header says what it changes, which objects, and names its undo file.
2. The number in the file name, the number in `start_migration(...)` and the number in `finish_migration(...)` are the same.
3. The file name written inside the file is the file's real name.
4. The part between start and finish does only what the header says. Look for `DROP`, `DELETE` and `TRUNCATE`: they need a reason.
5. The description and the affected objects in `finish_migration` match the change.

If any of these is wrong, do not run the file. Tell the author.

## 9. Run an approved migration

Only after the team agreed, the file is on GitHub, and it ran without error on a local database.

1. Open the file in a query tab on the right connection.
2. Click once in the editor so that **no text is highlighted**. If text is selected, pgAdmin runs only the selection.
3. Press the play button (or F5).

That is all. You do not write anything into the log yourself. The file does it.

Why step 2 matters:

| What gets executed | What happens |
|---|---|
| The whole file | The change and its log row are saved together. |
| A part that starts the migration but does not finish it | The database refuses to save it ("was started but not finished"). The change is undone. |
| Only the change statement, without the two helper lines | The change is applied and **not recorded**. Nothing can warn you. This is a manual change, and the team would not know about it. |

So never copy a single statement out of a migration file and run it on its own on Neon.

## 10. Check that it succeeded

- The **Data Output** tab shows the newest rows of the log. Your migration is the top row.
- The **Messages** tab ends with `Query returned successfully`.
- Refresh the Object Explorer and look for the changed object (the new column, view, and so on).

## 11. See the history record

Run `history_queries/B_latest_migrations.sql`. It lists the newest applied migrations first.

After version 2 you can also use the view:

```sql
SELECT version_label, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC;
```

## 12. Who ran it

The column `executed_by` (in the table: `installed_by`). It is the PostgreSQL login that was connected when the file ran. It is filled in by the database, not typed by a person. To see everything one login ran, use `history_queries/C_migrations_by_user.sql`.

## 13. When it ran

The column `executed_at` (in the table: `installed_on`). It is the database clock at the moment the migration started, to the second. It has no time zone: it is the time in the time zone of the database session.

## 14. What it changed

- `description`: one line written by the author
- `affected_objects`: the objects it created or changed, for example `public.trip`
- `filename`: open that file in the repository to see the exact SQL

`affected_objects` is empty for the baseline row, which was written before version 2.

## 15. Recognize errors

Look at the **Messages** tab.

- A line starting with `NOTICE:` or `WARNING:` is information, not a failure.
- A line starting with `ERROR:` is a failure. Nothing from that file was saved, and no row was added to the log, because every file is wrapped in `BEGIN` and `COMMIT`.

After an error, PostgreSQL may answer everything with `current transaction is aborted`. Run `ROLLBACK;` once and carry on.

| Message contains | Meaning | What to do |
|---|---|---|
| `Version 4 is already applied` | Someone ran it before. The message says who and when. | Nothing. Do not run it again. |
| `cannot be applied now ... the next one is` | An earlier version is missing in this database. | Run the earlier files first, in order. |
| `File name ... does not fit version` | The name inside the file is wrong. | Fix the file, test locally again. |
| `was started but not finished` | Only part of the file was run. Nothing was saved. | Run `ROLLBACK;`, clear the selection, run the whole file. |
| `was not called in this transaction` | Only the end of the file was run. Nothing was saved. | Same. |
| `Undo in reverse order` | A later version is still applied. | Undo the later one first. |
| `permission denied` | Your login may not do this here. | Ask the database owner. Do not look for a way around it. |
| `violates check constraint` | A value is not allowed. Values are case-sensitive. | Correct the value. |
| `Wrong database` | The database is not called `neondb`. | Check the connection. |

## 16. Avoid running something twice

You cannot apply a version twice by accident: `start_migration` checks the log first and stops with `already applied`. If two people press run at the same moment, the second one waits and then gets that message.

Before you run anything, you can check a version yourself with `history_queries/D_migration_by_version.sql`. Change the number in the first line.

`V002` creates the helper functions, so it does its own check: it stops with `Version 2 is already applied` if they are already there.

## 17. Save and review migration files in GitHub

**Save**: in pgAdmin, click the save icon. Save new migrations into `src/database/migrations/` of your repository folder. A star (`*`) after the tab title means there are unsaved changes.

**Check the names** before you upload:

```bash
bash tests/baseline_migrations/check_migration_files.sh
```

**Upload in the browser**

1. Open the repository on GitHub and go into the folder.
2. Click **Add file > Upload files** and drag the files in.
3. Write a short message, for example "Add V004 route number unique".
4. Choose **Create a new branch and start a pull request**, so a teammate reviews it before it reaches `main`.

**Review**: open the pull request, read the file with the five checks of section 8, and approve or comment. A file on GitHub has not changed any database. It is applied only when someone runs it (section 9).

Never put a password or a connection string in a file you commit.

## Practice on your own laptop first

1. Create an empty database called `neondb` on your local PostgreSQL 18 (right-click **Databases > Create > Database...**). If you already have a local `neondb` you want to keep, rename it first. Don't use `00_create_database.sql` for this: it creates a database with another name.
2. Run `src/database/schema/baseline_from_sqlserver.sql`, then `V002__add_migration_helpers.sql`, then `V003__add_trip_delay_view.sql`.
3. Try the example: in the same query tab run `SET itpms.allow_example = 'yes';` and then open and run `examples/V004__example_add_trip_cancellation_reason.sql`. The top row of the result is your own login and the current time.
4. Run it a second time. It stops with `Version 4 is already applied`.
5. Run `examples/U004__example_add_trip_cancellation_reason.sql` to undo it, and look at the log again.

To test everything in one go without touching any of your databases:

```bash
bash tests/baseline_migrations/run_local_tests.sh
```

## Final checklist

- [ ] I can explain what `start_migration` and `finish_migration` do.
- [ ] I ran the example on my laptop and saw my own login and time in the log.
- [ ] `run_local_tests.sh` ends with 0 failed on my computer.
- [ ] I did not run anything from `baseline/` or `examples/` on Neon.
- [ ] The team confirmed that versions 2 and 3 are both free on Neon `dev`.
- [ ] Ying has read `reports/proposed_fixes_for_ying.md` and decided about the patch.
- [ ] The database owner has decided who may run migrations and who may only read.
- [ ] After approval, the files listed in `src/database/migrations/neon_dev_checks/README.md` were run on Neon `dev` (all read-only) and the results noted.
- [ ] The use of an AI tool is disclosed as the course requires.
- [ ] The files are on a branch and a teammate has reviewed the pull request.
