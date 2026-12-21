#!/usr/bin/env bash
# Deletes the local database; it is recreated with the sample data on the next start.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -fv data/railops.*.db
