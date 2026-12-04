#!/usr/bin/env bash
# =====================================================================
# run_all.sh  --  builds the whole project database from scratch.
#
#   1. database/01_schema.sql   (tables, constraints, triggers)
#   2. database/02_data.sql     (sample data)
#   3. database/03_queries.sql  (queries; added in Phase 7, skipped if missing)
#
# Usage (Git Bash on Windows, or Linux/Mac):   bash run_all.sh
# Settings can be changed from outside, e.g.:  PGUSER=me PGDATABASE=test bash run_all.sh
# Output is saved to results/load_log.txt.
# =====================================================================
set -u

PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
PGDATABASE="${PGDATABASE:-prerequisite_maze}"
export PGHOST PGPORT PGUSER
export PGOPTIONS="-c client_min_messages=warning"   # hide the harmless "does not exist, skipping" notices

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
LOG="$ROOT/results/load_log.txt"
mkdir -p "$ROOT/results"

# ---- find psql (Git Bash often does not have it in PATH) ----
if command -v psql >/dev/null 2>&1; then
    PSQL="psql"
else
    PSQL="$(ls /c/Program\ Files/PostgreSQL/*/bin/psql.exe 2>/dev/null | sort -V | tail -n 1)"
fi
if [ -z "${PSQL:-}" ]; then
    echo "ERROR: psql not found. Add the PostgreSQL bin folder to PATH, e.g." >&2
    echo '  export PATH="$PATH:/c/Program Files/PostgreSQL/19/bin"' >&2
    exit 1
fi

# ---- password: ask once, so psql does not ask for every command ----
if [ -z "${PGPASSWORD:-}" ]; then
    read -r -s -p "Password for PostgreSQL user $PGUSER: " PGPASSWORD
    echo
    export PGPASSWORD
fi

say() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"; }

: > "$LOG"
say "run_all.sh started (server $PGHOST:$PGPORT, user $PGUSER, database $PGDATABASE)"

# ---- create the database if it does not exist ----
EXISTS=$("$PSQL" -d postgres -At -c "SELECT 1 FROM pg_database WHERE datname = '$PGDATABASE'" 2>>"$LOG")
if [ $? -ne 0 ]; then say "ERROR: cannot connect to the server (wrong password or server not running)"; exit 1; fi
if [ "$EXISTS" != "1" ]; then
    say "Database $PGDATABASE does not exist: creating it"
    "$PSQL" -d postgres -q -c "CREATE DATABASE \"$PGDATABASE\"" >>"$LOG" 2>&1 || { say "ERROR creating database"; exit 1; }
fi

run_sql() {   # run_sql <label> <file>
    say "STEP: $1  ($2)"
    if "$PSQL" -d "$PGDATABASE" -v ON_ERROR_STOP=1 -q -f "$ROOT/$2" >>"$LOG" 2>&1; then
        say "  OK"
    else
        say "  FAILED: see the messages above in $LOG"
        exit 1
    fi
}

run_schema_tests() {
    say "STEP: Check schema constraints  (database/schema_tests.sql)"
    # schema_tests.sql must run on an empty schema, before sample data.
    # Override the global warning-only setting so its PASS/FAIL NOTICEs are logged.
    if PGOPTIONS="" "$PSQL" -d "$PGDATABASE" -v ON_ERROR_STOP=1 -q -f "$ROOT/database/schema_tests.sql" >>"$LOG" 2>&1; then
        say "  OK"
    else
        say "  FAILED: see the messages above in $LOG"
        exit 1
    fi
}

run_sql "Create schema" "database/01_schema.sql"
run_schema_tests
run_sql "Load sample data" "database/02_data.sql"

say "Row counts after loading:"
"$PSQL" -d "$PGDATABASE" -q -P pager=off >>"$LOG" 2>&1 <<'SQL'
SELECT 'program' AS table_name, count(*) AS rows FROM program
UNION ALL SELECT 'curriculum_version', count(*) FROM curriculum_version
UNION ALL SELECT 'course', count(*) FROM course
UNION ALL SELECT 'course_version', count(*) FROM course_version
UNION ALL SELECT 'curriculum_course', count(*) FROM curriculum_course
UNION ALL SELECT 'prerequisite_group', count(*) FROM prerequisite_group
UNION ALL SELECT 'prerequisite_group_member', count(*) FROM prerequisite_group_member
UNION ALL SELECT 'course_equivalence', count(*) FROM course_equivalence
UNION ALL SELECT 'term', count(*) FROM term
UNION ALL SELECT 'room', count(*) FROM room
UNION ALL SELECT 'time_slot', count(*) FROM time_slot
UNION ALL SELECT 'instructor', count(*) FROM instructor
UNION ALL SELECT 'section', count(*) FROM section
UNION ALL SELECT 'section_meeting', count(*) FROM section_meeting
UNION ALL SELECT 'student', count(*) FROM student
UNION ALL SELECT 'registration', count(*) FROM registration
ORDER BY 1;
SQL

if [ -f "$ROOT/database/03_queries.sql" ]; then
    run_sql "Run queries" "database/03_queries.sql"
else
    say "STEP: queries skipped (database/03_queries.sql does not exist yet: Phase 7)"
fi

say "run_all.sh finished successfully"
