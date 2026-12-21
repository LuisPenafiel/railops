#!/usr/bin/env bash
# Interactive SQL console on the app database (data/railops.mv.db).
# Works while the app is running thanks to AUTO_SERVER=TRUE in the JDBC URL.
#   ./scripts/db-shell.sh                         -> interactive prompt (type 'exit' to leave)
#   ./scripts/db-shell.sh "SELECT * FROM trains"  -> run one statement
#   ./scripts/db-shell.sh -f sql/practica.sql     -> run a whole file
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f data/railops.mv.db ]]; then
    echo "Database not created yet: run  bash scripts/init-db.sh  (or start the app once)." >&2
    exit 1
fi
H2="$(bash scripts/h2-jar.sh)"
URL="jdbc:h2:./data/railops;AUTO_SERVER=TRUE"

if [[ "${1:-}" == "-f" ]]; then
    java -cp "$H2" org.h2.tools.RunScript -url "$URL" -user sa -password "" -script "$2" -showResults
elif [[ $# -gt 0 ]]; then
    java -cp "$H2" org.h2.tools.Shell -url "$URL" -user sa -password "" -sql "$1"
else
    java -cp "$H2" org.h2.tools.Shell -url "$URL" -user sa -password ""
fi
