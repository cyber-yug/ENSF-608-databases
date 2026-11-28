# Proposed fixes to three files in `src/database/schema/`

For: Ying. From: Yug Patel. Date: 2026-11-12.

These three files are yours, so I did not change them. They are in the repository exactly as you wrote them. While testing the migration files I found three things in them, and I prepared a fix for each as a patch so you can look at it and decide.

- The patch: `reports/proposed_schema_fixes.patch` (69 lines, three files)
- Nothing here was run on Neon.

## Summary

| # | File | Problem today | Proposed change | Tables changed? |
|---|---|---|---|---|
| 1 | `baseline_from_sqlserver.sql` | Stops and rolls back when PostGIS's table is in `public` | Last check counts the 34 ITPMS tables by name | No |
| 2 | `00_create_database.sql` | Creates a database the baseline then refuses | Create `neondb`, and say it is local only | No |
| 3 | `README.md` | Tells people to run file 2 as it is | Instructions corrected to match | No |

## 1. `baseline_from_sqlserver.sql`: the last check

**Original behaviour.** Section 0 (Guards) allows two tables to be in `public` already: `spatial_ref_sys` and `schema_migrations`. Section 9 (Verify and record) then counts **every** table in `public` and expects exactly 34:

```sql
SELECT count(*) INTO n FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
IF n <> 34 THEN -- ... THIS IS A TEMPORARY SOLUTION!!!
    RAISE EXCEPTION 'Post-check failed: expected 34 tables in public, found %.', n;
```

So on a database where those two tables exist, the script creates the 34 tables, counts 36, raises the error and rolls everything back. Tested on a local PostgreSQL 18.6 with a table marked as belonging to an extension (the way PostGIS marks `spatial_ref_sys`) plus `schema_migrations`:

```
ERROR: Post-check failed: expected 34 tables in public, found 36.
```

On an empty database the original works fine. That is the case all other tests use.

**Proposed behaviour.** Count only the 34 ITPMS tables, by name:

```sql
SELECT count(*) INTO n FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
  AND table_name IN ('app_user', 'employee', ... , 'proposal_route_stop');
IF n <> 34 THEN
    RAISE EXCEPTION 'Post-check failed: expected the 34 ITPMS tables in public, found % of them.', n;
```

Nothing else in the file changes. I did not simply change 34 to 36, because the count would be wrong again on a database without PostGIS.

**Tested with the patch applied to a copy:**

- it runs on a database that has `spatial_ref_sys` and `schema_migrations` (36 tables afterwards, the extension's table untouched),
- on an empty database it builds exactly the same schema as your original (`pg_dump --schema-only` is identical).

**Does it matter?** Only if the baseline still has to be run on a database with PostGIS, such as a new Neon branch. If Neon `dev` already has the 34 tables, the baseline will never run there again and this is just for the next person.

## 2. `00_create_database.sql`: the database name

**Original behaviour.** It runs `CREATE DATABASE ITPMS;`. PostgreSQL stores that as `itpms`. The baseline's first guard then says:

```
Wrong database: connect to neondb (currently connected to itpms).
```

So following file 00 and then the baseline cannot work.

**Proposed behaviour.** `CREATE DATABASE neondb;`, with a header that says this is for a local PostgreSQL only and never for Neon, where `neondb` already exists.

## 3. `README.md`

**Original.** "Run `00_create_datase.sql` in you PostgreSQL to create the database. Then, run the `baseline_from_sqlserver.sql` to create the schema." With file 2 as it is, that ends in the error above. The file name also has a typo (`datase`).

**Proposed.** Three numbered steps: create a local `neondb`, run the baseline on it, then run the `V` files. It says clearly that these files are not for Neon.

## How to look at it and apply it

Read the patch:

```bash
cat reports/proposed_schema_fixes.patch
```

Check that it would apply, without changing anything:

```bash
patch -p1 --dry-run < reports/proposed_schema_fixes.patch
```

Apply it, if you agree:

```bash
patch -p1 < reports/proposed_schema_fixes.patch
```

All three commands are run from the repository root. In a git clone, `git apply reports/proposed_schema_fixes.patch` does the same.

You can also take only part of it. The three files are separate sections of the patch.

## What depends on your answer

Nothing in the migration system needs these fixes. The per-table baseline, versions 2 and 3, the templates and all tests work with your files as they are.

The test script knows about this. With your original files it reports check 6.1 as a known issue (your baseline stops when PostGIS's table is present) and tests the fix from the patch on a temporary copy. If the patch is applied later, it notices and tests your file directly.

Until you decide, the READMEs tell people to create the local `neondb` by hand in pgAdmin and not to use `00_create_database.sql`.

## One note on how the originals were restored

I had edited these three files locally for one evening before putting them back. I restored them from the text I had of the originals, and the three files have exactly their original sizes again (31,602, 584 and 178 bytes). Please compare them once with your own copy or with GitHub. If anything differs, your version is the right one.
