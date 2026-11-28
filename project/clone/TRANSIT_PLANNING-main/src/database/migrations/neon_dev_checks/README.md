# Read-only checks for the Neon dev database

The files in this folder only check the Neon `dev` database. Each one is a single `SELECT` statement: nothing is created, changed or deleted.

Run them in this order, each in a pgAdmin query tab on the Neon `dev` connection, and note the result:

| Step | File                        | Question it answers                                                     |
| ---- | --------------------------- | ----------------------------------------------------------------------- |
| 1    | `N1_connection.sql`         | Am I on `neondb` with my own login, and is the log table there?         |
| 2    | `N2_migration_versions.sql` | Which migration versions are applied, and which were undone?            |
| 3    | `N3_application_tables.sql` | Are the 34 application tables there, and what else is in `public`?      |
| 4    | `N4_postgis.sql`            | Is PostGIS installed, which version, and does it own `spatial_ref_sys`? |

Before step 1, check that the connection is the `dev` branch: right-click the server > Properties > Connection, and compare the host name with the `dev` host in the Neon console. Do not run anything on production.

If you want extra protection, run this line first in the same query tab. After it, PostgreSQL itself refuses any change in that tab:

```sql
SET default_transaction_read_only = on;
```
