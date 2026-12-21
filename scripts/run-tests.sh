#!/usr/bin/env bash
# Runs all tests (JUnit 5 + Mockito and JUnit 4 + PowerMockito) and prints a short summary.
# Usage: ./scripts/run-tests.sh [TestClassName]     e.g. ./scripts/run-tests.sh DepartureBoardServiceTest
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

if [[ $# -gt 0 ]]; then
    mvn -B test -Dtest="$1"
else
    mvn -B test
fi
status=$?

reports=target/surefire-reports
if compgen -G "$reports/*.txt" > /dev/null; then
    echo
    echo "================ Summary per test class ================"
    # Each report line looks like: "Tests run: 6, Failures: 0, Errors: 0, Skipped: 0, Time elapsed: ..."
    grep -H "Tests run" "$reports"/*.txt \
        | sed -E 's|.*/com\.railops\.||; s|\.txt:Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+).*| \1 \2 \3|' \
        | awk '{ printf "%-45s tests=%-3s failures=%-3s errors=%s\n", $1, $2, $3, $4; t+=$2; f+=$3; e+=$4 }
               END { printf "%-45s tests=%-3s failures=%-3s errors=%s\n", "TOTAL", t, f, e }'
fi
exit $status
