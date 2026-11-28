#!/bin/bash
# Checks the migration FILES on your computer. It does not connect to any database.
#
#   bash tests/baseline_migrations/check_migration_files.sh
#
# It checks file names, version numbers, forward and undo pairs, that the file name written
# inside each file is the file's own name, and that no file contains a password or a
# connection string. Every line should start with PASS. The exit code is 0 when all pass.

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MIG="$ROOT/src/migrations"
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "PASS  $1"; }
bad() { fail=$((fail + 1)); echo "FAIL  $1"; [ -n "$2" ] && echo "$2" | sed 's/^/        /'; }
check() { if [ -z "$2" ]; then ok "$1"; else bad "$1" "$2"; fi; }   # label, list of problems (empty = fine)

cd "$MIG" || { echo "Cannot find $MIG"; exit 2; }

# L1: names in the migrations folder: V###__name.sql or U###__name.sql (templates excluded)
p=$(ls *.sql 2>/dev/null | grep -v '^TEMPLATE' | grep -v -E '^[VU][0-9]{3}__[a-z0-9]+(_[a-z0-9]+)*\.sql$')
check "L1 migration file names are V###__name.sql or U###__name.sql" "$p"

# L2: names in baseline/ and baseline/undo/
p=$( (cd baseline && ls *.sql | grep -v -E '^B[0-9]{3}__[a-z0-9]+(_[a-z0-9]+)*\.sql$'; cd undo && ls *.sql | grep -v -E '^UB[0-9]{3}__[a-z0-9]+(_[a-z0-9]+)*\.sql$') )
check "L2 baseline file names are B###__name.sql and UB###__name.sql" "$p"

# L3: names in examples/
p=$(ls examples/*.sql 2>/dev/null | sed 's|examples/||' | grep -v -E '^[VU][0-9]{3}__example_[a-z0-9_]+\.sql$')
check "L3 example file names are V###__example_name.sql or U###__example_name.sql" "$p"

# L4: no version number used by two V files
p=$(ls V*.sql 2>/dev/null | cut -c2-4 | sort | uniq -d)
check "L4 every V file has its own version number" "$p"

# L5: V versions start at 002 and have no gap
p=$(ls V*.sql 2>/dev/null | cut -c2-4 | sort | awk 'BEGIN { want = 2 } { if ($1 + 0 != want) print "expected version " want ", found " $1; want = $1 + 1 }')
check "L5 V versions run from 002 upwards without a gap" "$p"

# L6: every U file has a V file with the same number and name (also in examples/)
p=$(for d in . examples; do for u in "$d"/U[0-9]*.sql; do [ -e "$u" ] || continue; v="$d/V$(basename "$u" | cut -c2-)"; [ -e "$v" ] || echo "$u has no $v"; done; done)
check "L6 every undo file has its forward file" "$p"

# L7: B000, B001..B034, B999 exist once each, and each B001..B034 has its UB file with the same name
p=$( for n in 000 $(seq -f '%03g' 1 34) 999; do c=$(ls baseline/B${n}__*.sql 2>/dev/null | wc -l | tr -d ' '); [ "$c" = "1" ] || echo "B$n: $c file(s)"; done
     for b in baseline/B0[0-3][0-9]__create_*.sql; do n=$(basename "$b"); [ "$n" = "B000__create_schema_history.sql" ] && continue; [ -e "baseline/undo/U$n" ] || echo "no undo file for $n"; done
     c=$(ls baseline/undo/UB*.sql | wc -l | tr -d ' '); [ "$c" = "34" ] || echo "expected 34 undo files, found $c" )
check "L7 baseline is complete: B000, B001 to B034, B999, and 34 undo files" "$p"

# L8: the migration file name written inside a file (outside comments) is the file's own name
p=$(for f in [VU][0-9]*.sql examples/[VU][0-9]*.sql; do [ -e "$f" ] || continue; own=$(basename "$f")
      grep -v '^[[:space:]]*--' "$f" | grep -o -E "'[VU][0-9]{3}_+[a-z0-9_]*\.sql'" | tr -d "'" | sort -u | while read -r name; do
        [ "$name" = "$own" ] || echo "$f logs the name $name"; done; done)
check "L8 the file name logged by each migration is its own file name" "$p"

# L9: the version number passed to start_migration / finish_migration is the number in the file name
p=$(for f in [VU][0-9]*.sql examples/[VU][0-9]*.sql; do [ -e "$f" ] || continue; num=$(basename "$f" | cut -c2-4)
      grep -v '^[[:space:]]*--' "$f" | grep -o -E 'meta\.(start|finish)_migration\([0-9]+' | grep -o -E '[0-9]+$' | sort -u | while read -r v; do
        [ "$((10#$v))" = "$((10#$num))" ] || echo "$f calls the helper with version $v"; done; done)
check "L9 the version passed to the helper functions matches the file name" "$p"

# L10: every migration uses the helpers and is wrapped in BEGIN ... COMMIT
p=$(for f in [VU][0-9]*.sql examples/[VU][0-9]*.sql; do [ -e "$f" ] || continue; num=$(basename "$f" | cut -c2-4)
      grep -q '^BEGIN;' "$f" || echo "$f has no BEGIN;"; grep -q '^COMMIT;' "$f" || echo "$f has no COMMIT;"
      [ "$((10#$num))" -ge 2 ] || continue
      grep -q 'meta\.start_migration(' "$f"  || echo "$f does not call meta.start_migration"
      grep -q 'meta\.finish_migration(' "$f" || echo "$f does not call meta.finish_migration"; done)
check "L10 migrations are wrapped in BEGIN and COMMIT and use the helpers" "$p"

# L11: no undo file uses CASCADE in a statement
p=$(grep -l -i -E '^[^-]*\bCASCADE\b' U[0-9]*.sql examples/U[0-9]*.sql baseline/undo/*.sql 2>/dev/null)
check "L11 no undo file uses CASCADE" "$p"

# L12: no password or connection string anywhere in the database and test folders
p=$(grep -r -I -l -i -E 'postgres(ql)?://|password[[:space:]]*=|sslmode=|PGPASSWORD=.' "$ROOT/src/database" "$ROOT/src/migrations" "$ROOT/tests" "$ROOT/reports" "$ROOT/docs"/*.md 2>/dev/null | grep -v 'check_migration_files.sh')
check "L12 no password or connection string in the files" "$p"

echo
echo "FILE CHECK RESULT: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
