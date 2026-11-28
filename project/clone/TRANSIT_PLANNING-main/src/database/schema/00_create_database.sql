/* =====================================================================
   neondb -- create the PostgreSQL database (run ONCE, before the baseline)

   CREATE DATABASE cannot run inside a transaction, and a script cannot
   switch databases on its own, so this is a separate step.

   psql:    psql -U postgres -f 00_create_database.sql
   pgAdmin: right-click Databases > Create > Database..., name it neondb
            (or run this statement in a Query Tool connected to "postgres")
   ===================================================================== */
CREATE DATABASE neondb;
