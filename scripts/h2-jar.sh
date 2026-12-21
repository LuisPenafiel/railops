#!/usr/bin/env bash
# Prints the path of the H2 jar Maven downloaded (used by the db-* scripts).
set -euo pipefail
jar=$(find "${HOME}/.m2/repository/com/h2database/h2" -name 'h2-*.jar' 2>/dev/null | sort | tail -n 1)
if [[ -z "$jar" ]]; then
    echo "H2 jar not found. Run 'mvn compile' first." >&2
    exit 1
fi
echo "$jar"
