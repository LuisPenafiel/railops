#!/usr/bin/env bash
# Runs once when the Codespace is created (postCreateCommand in .devcontainer/devcontainer.json).
set -euo pipefail

echo ">> Installing native libraries JavaFX needs (GTK, OpenGL, fonts)..."
sudo apt-get update -qq
sudo apt-get install -y -qq libgtk-3-0 libxtst6 libgl1 libglib2.0-0 fonts-dejavu-core > /dev/null

echo ">> Making scripts executable..."
chmod +x scripts/*.sh

echo ">> Downloading Maven dependencies and compiling (first time takes a few minutes)..."
mvn -B -q -DskipTests test-compile

echo ">> Done. Try:  ./scripts/run-tests.sh   or   ./scripts/board-cli.sh"
