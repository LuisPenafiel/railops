#!/usr/bin/env bash
# Creates data/railops.mv.db from schema.sql + data.sql using H2's command-line tools.
# Used on Day 2, before the Java code can create the database by itself.
set -euo pipefail
cd "$(dirname "$0")/.."

H2="$(bash scripts/h2-jar.sh)"
URL="jdbc:h2:./data/railops;AUTO_SERVER=TRUE"

rm -f data/railops.*.db
for script in src/main/resources/db/schema.sql src/main/resources/db/data.sql; do
    echo ">> Running $script"
    java -cp "$H2" org.h2.tools.RunScript -url "$URL" -user sa -password "" -script "$script"
done
java -cp "$H2" org.h2.tools.Shell -url "$URL" -user sa -password "" \
    -sql "SELECT (SELECT COUNT(*) FROM stations) AS stations, (SELECT COUNT(*) FROM departures) AS departures"
