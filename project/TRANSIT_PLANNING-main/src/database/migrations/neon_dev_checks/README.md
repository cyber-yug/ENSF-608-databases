# Read-only checks for the Neon dev database

Written by Yug Patel, Group 12. Last updated 2026-11-12.

These files are for the day the team agrees to look at the real Neon `dev` database. None of them was run on Neon yet. They were tested on a local PostgreSQL 18.6 test server, with the session forced to read-only, to prove that they cannot change anything.

Every file is one SELECT statement. Nothing is created, changed or deleted.

Run them in this order, each in a pgAdmin query tab on the Neon `dev` connection, and note the result:

| Step | File | Question it answers |
|---|---|---|
| 1 | `N1_connection.sql` | Am I on `neondb` with my own login, and is the log table there? |
| 2 | `N2_migration_versions.sql` | Which versions are applied? Are 2 and 3 both free? |
| 3 | `N3_application_tables.sql` | Are the 34 application tables there, and what else is in `public`? |
| 4 | `N4_postgis.sql` | Is PostGIS installed, which version, and does it own `spatial_ref_sys`? |
| 5 | `tests/baseline_migrations/T01_structure_check.sql` | Do the 34 tables still have exactly the approved structure (version 1, or version 4 if V004 was run)? |
| 6 | `tests/baseline_migrations/T03_history_check.sql` | Is the log consistent? |
| 7 | `tests/baseline_migrations/T04_postgis_distance.sql` | Does a PostGIS distance calculation work? (result is in the Messages tab) |
| 8 | `src/migrations/history_queries/A_all_migrations.sql` | The full log, to keep with the results |

Before step 1, check that the connection is the `dev` branch: right-click the server > Properties > Connection, and compare the host name with the `dev` host in the Neon console. Do not run anything on production.

If you want extra protection, run this line first in the same query tab. After it, PostgreSQL itself refuses any change in that tab:

```sql
SET default_transaction_read_only = on;
```

What to do with the answers is in `reports/migration_system_change_summary.md`, section 5.
