#!/bin/bash
# Full local test run of the ITPMS migration system.
#
#   bash tests/baseline_migrations/run_local_tests.sh
#
# What it does
#   1. Creates a brand-new, private PostgreSQL server in a temporary folder on THIS computer.
#   2. Runs every migration and every test against it.
#   3. Stops that server and deletes the temporary folder, whatever the outcome.
#
# What it never does
#   It never connects to Neon or to your own PostgreSQL. Every connection goes to
#   127.0.0.1 on the test port below, to the server this script started itself.
#   It needs no password and reads none.
#
# Settings (optional):  PGBIN=/path/to/postgres/bin   ITPMS_TEST_PORT=54329
set -u

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PGBIN="${PGBIN:-/Library/PostgreSQL/18/bin}"
if [ ! -x "$PGBIN/initdb" ]; then PGBIN="$(dirname "$(command -v initdb 2>/dev/null || echo /nonexistent/initdb)")"; fi
if [ ! -x "$PGBIN/initdb" ]; then echo "PostgreSQL programs not found. Set PGBIN to the folder that contains initdb and psql."; exit 2; fi
PORT="${ITPMS_TEST_PORT:-54329}"
MIG="$ROOT/src/migrations"; BL="$MIG/baseline"; SCH="$ROOT/src/database/schema"; T="$ROOT/tests/baseline_migrations"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/itpms_mig_test.XXXXXX")"
unset PGPASSWORD PGSERVICE PGSERVICEFILE PGPASSFILE PGDATABASE PGOPTIONS
export PGHOST=127.0.0.1 PGPORT="$PORT" PGUSER=postgres PGCONNECT_TIMEOUT=5
pass=0; fail=0; skip=0

cleanup() { "$PGBIN/pg_ctl" -D "$WORK/data" -m immediate stop >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT

"$PGBIN/initdb" -D "$WORK/data" -U postgres -A trust --locale=C -E UTF8 >"$WORK/initdb.log" 2>&1 || { echo "initdb failed:"; tail -5 "$WORK/initdb.log"; exit 2; }
"$PGBIN/pg_ctl" -D "$WORK/data" -l "$WORK/server.log" -w start \
    -o "-p $PORT -c listen_addresses=127.0.0.1 -c unix_socket_directories=''" >/dev/null 2>&1 \
    || { echo "Could not start the test server on port $PORT (is the port in use? set ITPMS_TEST_PORT)."; tail -5 "$WORK/server.log"; exit 2; }
echo "Test server: $("$PGBIN/psql" -X -q -At -d postgres -c 'show server_version') on 127.0.0.1:$PORT (temporary)"

# ---- helpers ---------------------------------------------------------------------------
sql()   { "$PGBIN/psql" -X -q -At -v ON_ERROR_STOP=1 -d "${2:-neondb}" -c "$1" 2>&1; }
# runf FILE [DB] [USER] [EXTRA psql ARGS...]: prints OK, or the first error message
runf()  { local f="$1" db="${2:-neondb}" usr="${3:-postgres}"; shift; [ $# -gt 0 ] && shift; [ $# -gt 0 ] && shift
          local out rc; out=$(PGUSER="$usr" "$PGBIN/psql" -X -q -v ON_ERROR_STOP=1 -d "$db" "$@" -f "$f" 2>&1); rc=$?
          if [ $rc -eq 0 ]; then echo OK; else echo "$out" | grep -m1 'ERROR' | sed 's/^.*ERROR: *//'; fi; }
ro()    { local out rc; out=$(PGOPTIONS="-c default_transaction_read_only=on" PGUSER="${3:-postgres}" "$PGBIN/psql" -X -q -v ON_ERROR_STOP=1 -d "${2:-neondb}" -f "$1" 2>&1); rc=$?
          if [ $rc -eq 0 ] && [[ "$out" != *ERROR* ]]; then echo OK; else echo "$out" | grep -m1 'ERROR' | sed 's/^.*ERROR: *//'; fi; }
NEON="$MIG/neon_dev_checks"
# every read-only file must be exactly one statement that starts with SELECT or WITH
only_selects() { local q body bad=""
  for q in "$MIG"/history_queries/*.sql "$NEON"/N*.sql "$T/T01_structure_check.sql" "$T/T03_history_check.sql"; do
    body=$(grep -v '^[[:space:]]*--' "$q" | grep -v '^[[:space:]]*$')
    echo "$body" | head -1 | grep -q -i -E '^(select|with)([[:space:]]|$)' || bad="$bad $(basename "$q"):first-word"
    echo "$body" | grep -q -i -E '^[[:space:]]*(insert|update|delete|truncate|drop|alter|create|grant|revoke|copy|call|do|set|begin|commit)([[:space:]]|;|$)' && bad="$bad $(basename "$q"):write-keyword"
    [ "$(echo "$body" | grep -c ';')" = "1" ] || bad="$bad $(basename "$q"):statements"
  done; echo "${bad:-ONLY SELECT}"; }
notices() { "$PGBIN/psql" -X -q -v ON_ERROR_STOP=1 -d "${2:-neondb}" -f "$1" 2>&1 | sed -E 's/^.*(NOTICE|ERROR): +/\1 /'; }
expect() { if [[ "$2" == *"$3"* ]]; then pass=$((pass + 1)); echo "PASS  $1"; else fail=$((fail + 1)); echo "FAIL  $1"; echo "        got: $2"; echo "     wanted: $3"; fi; }
skipped() { skip=$((skip + 1)); echo "SKIP  $1"; echo "        why: $2"; }
count_tables() { sql "select count(*) from information_schema.tables where table_schema='public' and table_type='BASE TABLE'" "${1:-neondb}"; }
dump()  { "$PGBIN/pg_dump" --schema-only --no-owner --no-privileges -d neondb | grep -v -E '^\\(un)?restrict '; }
park()  { sql "ALTER DATABASE neondb RENAME TO $1" postgres >/dev/null; }      # put the current neondb aside
fetch() { sql "ALTER DATABASE $1 RENAME TO neondb" postgres >/dev/null; }      # bring a parked database back
fresh() { "$PGBIN/createdb" neondb; }
# a database that looks like one with PostGIS: a table owned by an extension, plus schema_migrations
fresh_like_postgis() { fresh; sql "CREATE EXTENSION citext; CREATE TABLE public.spatial_ref_sys (srid int PRIMARY KEY); ALTER EXTENSION citext ADD TABLE public.spatial_ref_sys; CREATE TABLE public.schema_migrations (version int)" >/dev/null; }
bfiles() { ls "$BL"/B0[0-3][0-9]__create_*.sql | grep -v 'B000__'; }
run_all_b() { local bad="" f r; while IFS= read -r f; do [ -n "${1:-}" ] && [ "$(basename "$f")" = "$1" ] && continue; r=$(runf "$f"); [ "$r" = OK ] || bad="$bad $(basename "$f"):$r"; done < <(bfiles); echo "${bad:-OK}"; }
mkmig() { mkdir -p "$WORK/mig"; cat > "$WORK/mig/$1"; }

echo; echo "### 1. Single-file baseline (schema/baseline_from_sqlserver.sql)"
fresh
expect "1.1 baseline runs on an empty database"              "$(runf "$SCH/baseline_from_sqlserver.sql")" "OK"
expect "1.2 it creates 34 tables in public"                  "$(count_tables)" "34"
dump > "$WORK/dump_single.sql"
expect "1.3 T01 structure check: 11 checks pass"             "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"
expect "1.4 T02 is for version 4 and refuses a version 1 database" "$(runf "$T/T02_constraints_and_relationships.sql")" "written for schema version 4"
expect "1.6 history queries A to E run before version 2"     "$(for q in "$MIG"/history_queries/*.sql; do runf "$q"; done | sort -u | tr '\n' ' ')" "OK "
expect "1.7 Neon dev checks N1 to N4 run before version 2"    "$(for q in "$NEON"/N*.sql; do runf "$q"; done | sort -u | tr '\n' ' ')" "OK "
expect "1.8 N3 uses the version 4 names, so on version 1 it misses the 2 renamed tables" "$(sql "$(cat "$NEON/N3_application_tables.sql")" | head -1)" "32 of 34 application tables present"
expect "1.9 N4 reports that PostGIS is not installed here"   "$(sql "$(cat "$NEON/N4_postgis.sql")" | cut -d'|' -f1,2)" "postgis|"
expect "1.10 N2 shows version 1 applied as BASELINE"         "$(sql "$(cat "$NEON/N2_migration_versions.sql")" | cut -d'|' -f1-3)" "1|APPLIED|BASELINE"
park build_single

echo; echo "### 2. Per-table baseline: order and guards"
fresh
expect "2.01 wrong database name is refused"                 "$(runf "$BL/B001__create_app_user.sql" postgres)" "Wrong database"
expect "2.02 table file before B000 is refused"              "$(runf "$BL/B002__create_employee.sql")" "meta.schema_history is missing"
expect "2.03 B000 runs"                                      "$(runf "$BL/B000__create_schema_history.sql")" "OK"
expect "2.04 B000 twice is refused"                          "$(runf "$BL/B000__create_schema_history.sql")" "already exists"
expect "2.05 child before parent is refused"                 "$(runf "$BL/B002__create_employee.sql")" "Parent table app_user is missing"
expect "2.06 B001 runs"                                      "$(runf "$BL/B001__create_app_user.sql")" "OK"
expect "2.07 B001 twice is refused"                          "$(runf "$BL/B001__create_app_user.sql")" "already exists"
expect "2.08 B999 before all tables is refused"              "$(runf "$BL/B999__record_baseline.sql")" "missing table(s)"
expect "2.09 the log is still empty (no false record)"       "$(sql 'select count(*) from meta.schema_history')" "0"
expect "2.10 B002 to B034 run in number order"               "$(run_all_b B001__create_app_user.sql)" "OK"
expect "2.11 34 tables exist"                                "$(count_tables)" "34"

echo; echo "### 3. Undo files of the baseline"
expect "3.1 undo out of order is stopped (no CASCADE)"       "$(runf "$BL/undo/UB001__create_app_user.sql")" "other objects depend on it"
sql "INSERT INTO transport_mode (mode_name, capacity_class) VALUES ('Local Bus','Low')" >/dev/null
expect "3.2 undo refuses a table that has rows"              "$(runf "$BL/undo/UB010__create_transport_mode.sql")" "holds 1 row(s)"
sql "DELETE FROM transport_mode" >/dev/null
bad=""; while IFS= read -r f; do r=$(runf "$f"); [ "$r" = OK ] || bad="$bad $(basename "$f"):$r"; done < <(ls -r "$BL"/undo/UB*.sql)
expect "3.3 UB034 to UB001 run in reverse order"             "${bad:-OK}" "OK"
expect "3.4 no application table is left"                    "$(count_tables)" "0"
expect "3.5 undo of a missing table is refused"              "$(runf "$BL/undo/UB001__create_app_user.sql")" "nothing to undo"
expect "3.6 B001 to B034 run again after the undo"           "$(run_all_b)" "OK"

echo; echo "### 4. Recording the baseline once"
expect "4.1 B999 runs"                                       "$(runf "$BL/B999__record_baseline.sql")" "OK"
expect "4.2 one row: version 1, BASELINE"                    "$(sql "select count(*)||'/'||min(version)||'/'||min(type) from meta.schema_history")" "1/1/BASELINE"
expect "4.3 B999 twice is refused"                           "$(runf "$BL/B999__record_baseline.sql")" "already recorded"
expect "4.4 table file after B999 is refused"                "$(runf "$BL/B001__create_app_user.sql")" "already applied"
expect "4.5 undo after B999 is refused"                      "$(runf "$BL/undo/UB034__create_proposal_route_stop.sql")" "recorded as applied"
expect "4.6 still exactly one log row"                       "$(sql 'select count(*) from meta.schema_history')" "1"

echo; echo "### 5. Same structure as Ying's baseline"
dump > "$WORK/dump_per_table.sql"
if diff -q "$WORK/dump_single.sql" "$WORK/dump_per_table.sql" >/dev/null; then d=IDENTICAL; else d=DIFFERENT; fi
expect "5.1 schema-only pg_dump is identical ($(wc -l < "$WORK/dump_per_table.sql" | tr -d ' ') lines)" "$d" "IDENTICAL"
expect "5.2 T01 structure check: 11 checks pass"             "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"
expect "5.3 T06 is for version 4 and refuses a database without version 2" "$(runf "$T/T06_v004_constraints.sql")" "Version 2 is not applied"
expect "5.4 T03 history check: 7 checks pass"                "$(sql "$(cat "$T/T03_history_check.sql")" | grep -c '|PASS$')" "7"
park build_per_table

echo; echo "### 6. PostGIS compatibility (simulated: a table that belongs to an extension)"
PATCH="$ROOT/reports/proposed_schema_fixes.patch"
PSCH="$WORK/patched/src/database/schema"; mkdir -p "$PSCH"; cp "$SCH"/*.sql "$SCH"/README.md "$PSCH/"
if grep -q "count only the 34 ITPMS tables" "$SCH/baseline_from_sqlserver.sql"; then
    echo "NOTE  the proposed fix is already in schema/baseline_from_sqlserver.sql; testing that file"
else
    fresh_like_postgis
    expect "6.1 KNOWN ISSUE: Ying's original baseline stops when PostGIS's table is present" "$(runf "$SCH/baseline_from_sqlserver.sql")" "Post-check failed: expected 34 tables in public, found 36"
    expect "6.2 that stop rolled everything back (only the two other tables remain)" "$(count_tables)" "2"
    "$PGBIN/dropdb" neondb
    expect "6.3 the proposed fix (reports/proposed_schema_fixes.patch) applies cleanly" "$(cd "$WORK/patched" && patch -p1 -s < "$PATCH" 2>&1; echo "rc=$?")" "rc=0"
fi
fresh_like_postgis
expect "6.4 with the proposed fix the baseline runs with spatial_ref_sys and schema_migrations present" "$(runf "$PSCH/baseline_from_sqlserver.sql")" "OK"
expect "6.5 public has the 34 tables plus those two"         "$(count_tables)" "36"
expect "6.6 the extension table is untouched"                "$(sql "select count(*) from pg_depend d join pg_class c on c.oid=d.objid where c.relname='spatial_ref_sys' and d.deptype='e'")" "1"
expect "6.7 T01 passes and lists the two other tables"       "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -E '\|PASS$|schema_migrations, spatial_ref_sys\|INFO$' | wc -l | tr -d ' ')" "12"
expect "6.8 N3 marks spatial_ref_sys as an extension table"  "$(sql "$(cat "$NEON/N3_application_tables.sql")" | grep '^2|spatial_ref_sys')" "NOT AN APPLICATION TABLE|t|postgres|citext"
"$PGBIN/dropdb" neondb; fresh
runf "$PSCH/baseline_from_sqlserver.sql" >/dev/null; dump > "$WORK/dump_patched.sql"
expect "6.9 the proposed fix does not change the schema that is built" "$(diff -q "$WORK/dump_single.sql" "$WORK/dump_patched.sql" >/dev/null && echo IDENTICAL || echo DIFFERENT)" "IDENTICAL"
"$PGBIN/dropdb" neondb; fresh_like_postgis
expect "6.10 B000 accepts a database with an extension table" "$(runf "$BL/B000__create_schema_history.sql")" "OK"
expect "6.11 B001 to B034 run there"                         "$(run_all_b)" "OK"
expect "6.12 B999 counts the 34 tables by name and records"  "$(runf "$BL/B999__record_baseline.sql")" "OK"
sql "CREATE TABLE public.stray_table (x int)" >/dev/null; park build_postgis_like; fresh; sql "CREATE TABLE public.stray_table (x int)" >/dev/null
expect "6.13 B000 still refuses a real leftover table"       "$(runf "$BL/B000__create_schema_history.sql")" "already contains tables (stray_table)"
"$PGBIN/dropdb" neondb
out=$(notices "$T/T04_postgis_distance.sql" build_postgis_like)
if [[ "$out" == *SKIPPED* ]]; then skipped "6.14 T04 distance calculation with real PostGIS" "PostGIS is not installed on this computer; run T04 on Neon (read-only)"; else expect "6.14 T04 distance calculation with real PostGIS" "$out" "PASS  G01"; fi

echo; echo "### 7. Incremental migrations and automatic history"
fetch build_per_table
expect "7.01 B files are refused where the single-file baseline ran" "$(park tmp_pt; fetch build_single; runf "$BL/B001__create_app_user.sql"; park build_single; fetch tmp_pt)" "already applied"
expect "7.02a V003 before V002 is refused (the helpers do not exist yet)" "$(runf "$MIG/V003__add_trip_delay_view.sql")" "meta.start_migration"
expect "7.02b that refusal left nothing behind"              "$(sql "select (to_regclass('public.v_trip_delay') is null)||'/'||(select count(*) from meta.schema_history)")" "true/1"
before=$(sql "select md5(string_agg(installed_rank||'|'||version||'|'||description||'|'||type||'|'||script||'|'||coalesce(notes,'')||'|'||installed_by||'|'||installed_on||'|'||execution_time_ms||'|'||success, ';' order by installed_rank)) from meta.schema_history")
expect "7.02 V002 runs after the per-table baseline (adds the helpers)" "$(runf "$MIG/V002__add_migration_helpers.sql")" "OK"
after=$(sql "select md5(string_agg(installed_rank||'|'||version||'|'||description||'|'||type||'|'||script||'|'||coalesce(notes,'')||'|'||installed_by||'|'||installed_on||'|'||execution_time_ms||'|'||success, ';' order by installed_rank)) from meta.schema_history where version < 2")
expect "7.04 older log rows are unchanged by V002"           "$([ "$before" = "$after" ] && echo SAME || echo CHANGED)" "SAME"
expect "7.05 older rows have an empty affected_objects"      "$(sql "select count(*) from meta.schema_history where version < 2 and affected_objects is not null")" "0"
expect "7.07 V002 twice is refused"                          "$(runf "$MIG/V002__add_migration_helpers.sql")" "already applied"
expect "7.03 V003 runs (adds the view v_trip_delay)"         "$(runf "$MIG/V003__add_trip_delay_view.sql")" "OK"
expect "7.03a V003 recorded itself: what, where, file name"  "$(sql "select version||'|'||type||'|'||script||'|'||affected_objects||'|'||installed_by from meta.schema_history where version = 3")" "3|SQL|V003__add_trip_delay_view.sql|public.v_trip_delay|postgres"
expect "7.03b the view calculates a delay in minutes"        "$(sql "select string_agg(column_name, ',' order by ordinal_position) from information_schema.columns where table_schema='public' and table_name='v_trip_delay'")" "trip_id,schedule_id,service_date,delay_min"
expect "7.02c V003 a second time is refused and adds no second row" "$(runf "$MIG/V003__add_trip_delay_view.sql" | cut -c1-28)|$(sql "select count(*) from meta.schema_history where version = 3")" "Version 3 is already applied|1"
expect "7.06 log shows versions 1, 2, 3 in order"            "$(sql "select string_agg(version||':'||type, ',' order by installed_rank) from meta.schema_history")" "1:BASELINE,2:SQL,3:SQL"
expect "7.08 the 34 tables are still the approved structure" "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"

# team-like roles: a group that may run migrations, one member of it, and a read-only member
sql "CREATE ROLE itpms_migrator NOLOGIN; CREATE ROLE mig_ying LOGIN IN ROLE itpms_migrator; CREATE ROLE reader_tirth LOGIN;
     ALTER TABLE public.trip OWNER TO itpms_migrator; GRANT CREATE ON SCHEMA public TO itpms_migrator;
     GRANT USAGE ON SCHEMA meta TO itpms_migrator, reader_tirth;
     GRANT SELECT, INSERT ON meta.schema_history TO itpms_migrator;
     GRANT SELECT, INSERT, DELETE ON meta.migration_in_progress TO itpms_migrator;
     GRANT SELECT ON meta.schema_history TO reader_tirth;
     GRANT SELECT ON meta.v_migration_history TO itpms_migrator, reader_tirth" >/dev/null
EX="$MIG/examples/V004__example_add_trip_cancellation_reason.sql"; EXU="$MIG/examples/U004__example_add_trip_cancellation_reason.sql"
LATCH="SET itpms.allow_example = 'yes'"
expect "7.09 example migration is refused without its safety latch" "$(runf "$EX" neondb mig_ying)" "demonstration migration"
expect "7.10 example migration V004 runs as login mig_ying"  "$(runf "$EX" neondb mig_ying -c "$LATCH")" "OK"
expect "7.11 WHO: the log holds the login that ran it"       "$(sql "select installed_by from meta.schema_history where version = 4")" "mig_ying"
expect "7.12 WHEN: the log holds the database time of the run" "$(sql "select installed_on between localtimestamp - interval '60 seconds' and localtimestamp + interval '5 seconds' from meta.schema_history where version = 4")" "t"
expect "7.13 WHAT, WHERE, WHICH are recorded exactly"        "$(sql "select version||'|'||type||'|'||script||'|'||description||'|'||affected_objects||'|'||success from meta.schema_history where version = 4")" "4|SQL|V004__example_add_trip_cancellation_reason.sql|Added column trip.cancellation_reason and a CHECK that only a cancelled trip can have a reason|public.trip|true"
expect "7.14 the change itself is there (new column)"        "$(sql "select count(*) from information_schema.columns where table_name='trip' and column_name='cancellation_reason'")" "1"
expect "7.15 running V004 again is refused"                  "$(runf "$EX" neondb mig_ying -c "$LATCH")" "Version 4 is already applied"
expect "7.16 still exactly one row for version 4"            "$(sql "select count(*) from meta.schema_history where version = 4")" "1"

mkmig V006__set_role_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(6, 'V006__set_role_test.sql');
CREATE VIEW public.v_set_role_test AS SELECT 1 AS x;
SELECT meta.finish_migration(6, 'V006__set_role_test.sql', 'Test: created view v_set_role_test', 'public.v_set_role_test');
COMMIT;
EOF
mkmig V005__bad_name_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'V005_bad_name_test.sql');
CREATE VIEW public.v_bad_name AS SELECT 1 AS x;
SELECT meta.finish_migration(5, 'V005_bad_name_test.sql', 'Test', 'public.v_bad_name');
COMMIT;
EOF
mkmig V005__wrong_number_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'V007__wrong_number_test.sql');
COMMIT;
EOF
mkmig V005__failing_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'V005__failing_test.sql');
ALTER TABLE public.trip ADD COLUMN t_fail int;
SELECT 1 / 0;
SELECT meta.finish_migration(5, 'V005__failing_test.sql', 'Test: must never be recorded', 'public.trip');
COMMIT;
EOF
mkmig V005__no_start_test.sql <<'EOF'
BEGIN;
CREATE VIEW public.v_no_start AS SELECT 1 AS x;
SELECT meta.finish_migration(5, 'V005__no_start_test.sql', 'Test: no start', 'public.v_no_start');
COMMIT;
EOF
mkmig V005__no_begin_test.sql <<'EOF'
SELECT meta.start_migration(5, 'V005__no_begin_test.sql');
CREATE VIEW public.v_no_begin AS SELECT 1 AS x;
SELECT meta.finish_migration(5, 'V005__no_begin_test.sql', 'Test: no BEGIN', 'public.v_no_begin');
EOF
mkmig V005__unfinished_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'V005__unfinished_test.sql');
CREATE VIEW public.v_unfinished AS SELECT 1 AS x;
COMMIT;
EOF
mkmig V005__concurrency_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'V005__concurrency_test.sql');
SELECT pg_sleep(3);
CREATE VIEW public.v_concurrency_test AS SELECT 1 AS x;
SELECT meta.finish_migration(5, 'V005__concurrency_test.sql', 'Test: created view v_concurrency_test', 'public.v_concurrency_test');
COMMIT;
EOF
mkmig U005__concurrency_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(5, 'U005__concurrency_test.sql', 'UNDO');
DROP VIEW public.v_concurrency_test;
SELECT meta.finish_migration(5, 'U005__concurrency_test.sql', 'Undo: dropped view v_concurrency_test', 'public.v_concurrency_test', NULL, 'UNDO');
COMMIT;
EOF
mkmig U006__set_role_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(6, 'U006__set_role_test.sql', 'UNDO');
DROP VIEW public.v_set_role_test;
SELECT meta.finish_migration(6, 'U006__set_role_test.sql', 'Undo: dropped view v_set_role_test', 'public.v_set_role_test', NULL, 'UNDO');
COMMIT;
EOF
mkmig V004__reader_test.sql <<'EOF'
BEGIN;
SELECT meta.start_migration(4, 'V004__reader_test.sql');
SELECT meta.finish_migration(4, 'V004__reader_test.sql', 'Test: a reader must not be able to record', 'public.trip');
COMMIT;
EOF
M="$WORK/mig"
expect "7.17 a version out of order (6 before 5) is refused" "$(runf "$M/V006__set_role_test.sql")" "the next one is 5"
expect "7.18 a file name with one underscore is refused"     "$(runf "$M/V005__bad_name_test.sql")" "does not fit version 5"
expect "7.19 a file name with another number is refused"     "$(runf "$M/V005__wrong_number_test.sql")" "does not fit version 5"
expect "7.20 a migration that fails in the middle reports the error" "$(runf "$M/V005__failing_test.sql")" "division by zero"
expect "7.21 after the failure: no log row, no half-made change" "$(sql "select (select count(*) from meta.schema_history where version = 5)||'/'||(select count(*) from information_schema.columns where table_name='trip' and column_name='t_fail')")" "0/0"
expect "7.22 finish without start is refused"                "$(runf "$M/V005__no_start_test.sql")" "was not called in this transaction"
expect "7.23 statements sent one by one without BEGIN: refused at the first one" "$(runf "$M/V005__no_begin_test.sql")" "was started but not finished"
expect "7.23a ... and the change after it never ran"         "$(sql "select to_regclass('public.v_no_begin') is null")" "t"
expect "7.23b start and change without finish: COMMIT is refused" "$(runf "$M/V005__unfinished_test.sql")" "was started but not finished"
expect "7.23c ... and the change was undone"                 "$(sql "select to_regclass('public.v_unfinished') is null")" "t"
expect "7.23d a selected part sent as one block (as pgAdmin does) is refused" "$(sql "SELECT meta.start_migration(5, 'V005__partial_test.sql'); CREATE VIEW public.v_partial AS SELECT 1 AS x;")" "was started but not finished"
expect "7.23e ... and the change was undone"                 "$(sql "select to_regclass('public.v_partial') is null")" "t"
expect "7.23f LIMIT: a statement run completely on its own is a manual change (applied, not recorded)" "$(sql "CREATE VIEW public.v_manual AS SELECT 1 AS x; select (to_regclass('public.v_manual') is not null)||'/'||(select count(*) from meta.schema_history where affected_objects like '%v_manual%')"; sql "DROP VIEW public.v_manual" >/dev/null)" "true/0"
expect "7.23g the marker table is empty between migrations"  "$(sql "select count(*) from meta.migration_in_progress")" "0"
expect "7.24 none of the refused attempts left a log row"    "$(sql "select count(*) from meta.schema_history where version >= 5")" "0"

# two people run the same migration at the same moment
(runf "$M/V005__concurrency_test.sql" > "$WORK/c1.txt") & sleep 1; (runf "$M/V005__concurrency_test.sql" > "$WORK/c2.txt") & wait
expect "7.25 concurrent run: exactly one of the two succeeds" "$(cat "$WORK/c1.txt" "$WORK/c2.txt" | grep -c '^OK$')" "1"
expect "7.26 concurrent run: the other one is told it is already applied" "$(cat "$WORK/c1.txt" "$WORK/c2.txt" | grep -v '^OK$')" "Version 5 is already applied"
expect "7.27 concurrent run: exactly one log row"            "$(sql "select count(*) from meta.schema_history where version = 5")" "1"

expect "7.28 after SET ROLE the migration still runs"        "$(runf "$M/V006__set_role_test.sql" neondb mig_ying -c 'SET ROLE itpms_migrator')" "OK"
expect "7.29 WHO is still the login, not the borrowed role"  "$(sql "select installed_by from meta.schema_history where version = 6")" "mig_ying"

expect "7.30 undo out of order (4 while 6 is applied) is refused" "$(runf "$EXU" neondb mig_ying)" "Undo in reverse order"
expect "7.31 U006 and U005 run in reverse order"             "$(runf "$M/U006__set_role_test.sql"; runf "$M/U005__concurrency_test.sql")" "OK
OK"
expect "7.32 example undo U004 runs"                         "$(runf "$EXU" neondb mig_ying)" "OK"
expect "7.33 the undo is recorded as UNDO with who ran it"   "$(sql "select type||'|'||script||'|'||installed_by from meta.schema_history where version = 4 order by installed_rank desc limit 1")" "UNDO|U004__example_add_trip_cancellation_reason.sql|mig_ying"
expect "7.34 the undone change is gone (column removed)"     "$(sql "select count(*) from information_schema.columns where table_name='trip' and column_name='cancellation_reason'")" "0"
expect "7.35 undo twice is refused"                          "$(runf "$EXU" neondb mig_ying)" "nothing to undo"
expect "7.36 after the undos the structure is the approved one again" "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"
expect "7.37 U002 is refused while version 3 is still applied" "$(runf "$MIG/U002__add_migration_helpers.sql")" "Undo in reverse order"

echo; echo "### 8. Reading the history, and who may change it"
expect "8.1 read-only member can read the log and the view"  "$(PGUSER=reader_tirth sql "select (select count(*) > 0 from meta.schema_history)||'/'||(select count(*) > 0 from meta.v_migration_history)")" "true/true"
expect "8.2 read-only member cannot INSERT into the log"     "$(PGUSER=reader_tirth sql "insert into meta.schema_history (version, description, type, script, execution_time_ms, success) values (99,'x','SQL','x',0,true)")" "permission denied"
expect "8.3 read-only member cannot UPDATE the log"          "$(PGUSER=reader_tirth sql "update meta.schema_history set description = 'x'")" "permission denied"
expect "8.4 read-only member cannot DELETE from the log"     "$(PGUSER=reader_tirth sql "delete from meta.schema_history")" "permission denied"
expect "8.5 read-only member cannot record a migration"      "$(runf "$M/V004__reader_test.sql" neondb reader_tirth)" "permission denied"
expect "8.6 migration runner cannot UPDATE the log (append-only)" "$(PGUSER=mig_ying sql "update meta.schema_history set description = 'x'")" "permission denied"
expect "8.7 migration runner cannot DELETE from the log"     "$(PGUSER=mig_ying sql "delete from meta.schema_history")" "permission denied"
expect "8.8 history queries A to E run as the read-only member" "$(for q in "$MIG"/history_queries/*.sql; do runf "$q" neondb reader_tirth; done | sort -u | tr '\n' ' ')" "OK "
expect "8.9 query B shows the newest applied migration first" "$(PGUSER=reader_tirth sql "$(cat "$MIG/history_queries/B_latest_migrations.sql")" | head -1 | cut -d'|' -f1,2)" "V006|mig_ying"
expect "8.9a history queries A to E run in a read-only session" "$(for q in "$MIG"/history_queries/*.sql; do ro "$q"; done | sort -u | tr '\n' ' ')" "OK "
expect "8.9b Neon dev checks N1 to N4 run in a read-only session" "$(for q in "$NEON"/N*.sql; do ro "$q" neondb reader_tirth; done | sort -u | tr '\n' ' ')" "OK "
expect "8.9c T01, T03 and T04 run in a read-only session"    "$(for q in "$T/T01_structure_check.sql" "$T/T03_history_check.sql" "$T/T04_postgis_distance.sql"; do ro "$q"; done | sort -u | tr '\n' ' ')" "OK "
expect "8.9d control: the same read-only session refuses a write" "$(PGOPTIONS='-c default_transaction_read_only=on' sql "create table public.should_not_exist (x int)")" "read-only transaction"
expect "8.9e every query and check file is one statement that starts with SELECT or WITH" "$(only_selects)" "ONLY SELECT"
expect "8.10 T03 history check: 7 checks pass"               "$(sql "$(cat "$T/T03_history_check.sql")" | grep -c '|PASS$')" "7"
expect "8.11 T05 workflow test"                              "$(notices "$T/T05_migration_workflow.sql" | grep 'T05 RESULT')" "21 passed, 0 failed"
expect "8.12 T05 left no log row behind"                     "$(sql "select count(*) from meta.schema_history where script like '%t05_test%'")" "0"

echo; echo "### 9. Versions 2 and 3 on a database built with the single-file baseline, and their undo"
park build_per_table; fetch build_single
expect "9.1 V002 runs on the single-file build"              "$(runf "$MIG/V002__add_migration_helpers.sql")" "OK"
expect "9.2 U002 runs when nothing later was recorded"       "$(runf "$MIG/U002__add_migration_helpers.sql")" "OK"
expect "9.3 helpers, view, marker table and column are gone"               "$(sql "select (to_regprocedure('meta.start_migration(int,text,text)') is null)||'/'||(to_regclass('meta.v_migration_history') is null)||'/'||(to_regclass('meta.migration_in_progress') is null)||'/'||(select count(*) from information_schema.columns where table_schema='meta' and column_name='affected_objects')")" "true/true/true/0"
expect "9.4 the undo is in the log; earlier rows are intact" "$(sql "select string_agg(version||':'||type, ',' order by installed_rank) from meta.schema_history")" "1:BASELINE,2:SQL,2:UNDO"
expect "9.5 V002 can be applied again after its undo"        "$(runf "$MIG/V002__add_migration_helpers.sql")" "OK"
expect "9.5a V003 runs and creates the view"                 "$(runf "$MIG/V003__add_trip_delay_view.sql")|$(sql "select to_regclass('public.v_trip_delay') is not null")" "OK|t"
expect "9.5b U002 while version 3 is applied is refused"     "$(runf "$MIG/U002__add_migration_helpers.sql")" "Undo in reverse order"
expect "9.5c U003 runs and removes the view"                 "$(runf "$MIG/U003__add_trip_delay_view.sql")|$(sql "select to_regclass('public.v_trip_delay') is null")" "OK|t"
expect "9.5d the undo of version 3 is recorded"              "$(sql "select type||'|'||script||'|'||affected_objects from meta.schema_history where version = 3 order by installed_rank desc limit 1")" "UNDO|U003__add_trip_delay_view.sql|public.v_trip_delay"
expect "9.5e U002 now refuses: it would delete recorded objects" "$(runf "$MIG/U002__add_migration_helpers.sql")" "would delete that information"
expect "9.5f V003 can be applied again after its undo"       "$(runf "$MIG/V003__add_trip_delay_view.sql")" "OK"
expect "9.6 T03 history check still passes"                  "$(sql "$(cat "$T/T03_history_check.sql")" | grep -c '|PASS$')" "7"

echo; echo "### 10. Version 4 (names and NOT NULL), its undo, and the seed data"
V4="$MIG/V004__correct_names_and_nullability.sql"; U4="$MIG/U004__correct_names_and_nullability.sql"; SEED="$ROOT/src/database/seed"
sql "INSERT INTO stop (stop_code, stop_name, latitude, longitude) VALUES ('NULLTYPE', 'stop without a type', 51.0, -114.0)" >/dev/null
expect "10.01 V004 stops while a target column still holds NULL" "$(runf "$V4")" "populate NULL values in these columns first: stop.stop_type"
expect "10.02 ... and changed nothing (old name, no version 4 row)" "$(sql "select (to_regclass('public.community_route_stop') is not null)||'/'||(select count(*) from meta.schema_history where version = 4)")" "true/0"
sql "DELETE FROM stop" >/dev/null
expect "10.03 V004 runs"                                     "$(runf "$V4")" "OK"
expect "10.04 V004 recorded itself: what, which file, who"   "$(sql "select version||'|'||type||'|'||script||'|'||installed_by from meta.schema_history where version = 4")" "4|SQL|V004__correct_names_and_nullability.sql|postgres"
expect "10.05 V004 twice is refused"                         "$(runf "$V4")" "Version 4 is already applied"
expect "10.06 T01 structure check at version 4: 11 checks pass" "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"
expect "10.06a N3 finds 34 of 34 application tables at version 4" "$(sql "$(cat "$NEON/N3_application_tables.sql")" | head -1)" "34 of 34 application tables present"
expect "10.07 T03 history check: 7 checks pass"              "$(sql "$(cat "$T/T03_history_check.sql")" | grep -c '|PASS$')" "7"
expect "10.08 T06 version 4 names and NOT NULL rules"        "$(notices "$T/T06_v004_constraints.sql" | grep 'T06 RESULT')" "22 passed, 0 failed"
expect "10.09 T02 constraints and relationships at version 4" "$(notices "$T/T02_constraints_and_relationships.sql" | grep 'T02 RESULT')" "48 passed, 0 failed"
expect "10.10 T02 and T06 left no rows behind"               "$(sql 'select count(*) from app_user')" "0"
expect "10.11 T05 workflow test at version 4"                "$(notices "$T/T05_migration_workflow.sql" | grep 'T05 RESULT')" "21 passed, 0 failed"
expect "10.12 U004 runs"                                     "$(runf "$U4")" "OK"
expect "10.13 after U004 the structure is exactly version 1 again (T01)" "$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "11"
expect "10.14 U004 twice is refused"                         "$(runf "$U4")" "nothing to undo"
expect "10.15 V004 can be applied again after its undo"      "$(runf "$V4")|$(sql "$(cat "$T/T01_structure_check.sql")" | grep -c '|PASS$')" "OK|11"
bad=""; for f in "$SEED"/0[1-7]_*.sql; do r=$(runf "$f"); [ "$r" = OK ] || bad="$bad $(basename "$f"):$r"; done
expect "10.16 seed files 01 to 07 load in order"             "${bad:-OK}" "OK"
expect "10.17 seed: no table is empty"                       "$(sql "select count(*) from information_schema.tables t where t.table_schema='public' and t.table_type='BASE TABLE' and (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from public.%I', t.table_name), false, true, '')))[1]::text = '0'")" "0"
expect "10.18 seed: the 16 rule checks of 99_check_seed.sql are ok" "$(sql "$(cat "$SEED/99_check_seed.sql")" | grep -c '|t$')/$(sql "$(cat "$SEED/99_check_seed.sql")" | grep -c '|f$')" "16/0"
expect "10.19 seed: a seed file run a second time is refused" "$(runf "$SEED/01_users.sql")" "already has rows"
expect "10.20 T03 history check still passes with data"      "$(sql "$(cat "$T/T03_history_check.sql")" | grep -c '|PASS$')" "7"

echo; echo "### 11. Files on disk"
expect "11.1 check_migration_files.sh: all file checks pass" "$(bash "$T/check_migration_files.sh" | tail -1)" ", 0 failed"

echo
echo "LOCAL TEST RESULT: $((pass + fail + skip)) checks: $pass passed, $fail failed, $skip skipped"
[ "$fail" -eq 0 ]
