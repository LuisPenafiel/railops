#!/usr/bin/env bash
# Opens the JavaFX window.
# In Codespaces: open the "Ports" tab, click the globe icon on port 6080 (password: vscode)
# to see the desktop where the window appears.
set -euo pipefail
cd "$(dirname "$0")/.."

export DISPLAY="${DISPLAY:-:1}"
if ! ls /tmp/.X11-unix/X"${DISPLAY#:}" > /dev/null 2>&1; then
    echo "No X display found on $DISPLAY."
    echo "In Codespaces the desktop-lite feature provides one; locally you need a desktop session."
    echo "If the window does not appear, use: bash scripts/board-cli.sh (terminal version)."
fi
mvn -B -q javafx:run
