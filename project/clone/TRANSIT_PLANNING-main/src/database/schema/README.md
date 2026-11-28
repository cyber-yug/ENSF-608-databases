# Schema

This folder creates the ITPMS database at version 1 (the baseline). The full build order is in the [root README](../../../README.md#how-to-build-the-database).

| File                          | What it does                                                                                                                             |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `00_create_database.sql`      | Creates an empty database named `neondb`. Run it once while connected to the `postgres` database, or create the database in pgAdmin. |
| `baseline_from_sqlserver.sql` | Creates the 34 tables in `public` and the log table `meta.schema_history`, and records version 1.                                        |

Enable PostGIS before running the baseline (`CREATE EXTENSION IF NOT EXISTS postgis;`). The baseline's final check expects 35 tables in `public`: the 34 tables plus PostGIS's `spatial_ref_sys`.

The baseline stops and changes nothing unless:

- it is connected to a database named `neondb`;
- `public` has no tables other than `spatial_ref_sys`;
- the server is PostgreSQL 18 or later (needed for the virtual generated column `feature_type.is_accessibility`);
- it has not run before (`meta.schema_history` does not exist yet).

Do not run either file on Neon. The Neon database already has the baseline.
