#!/usr/bin/env bash
# Prints the departure board in the terminal. No graphical display needed.
set -euo pipefail
cd "$(dirname "$0")/.."
mvn -B -q compile exec:java -Dexec.args="--cli" -Dstdout.encoding=UTF-8
