#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
.venv/bin/python scripts/oracle.py start
.venv/bin/python scripts/oracle.py verify
export GAMEVAULT_DSN=127.0.0.1:1521/FREEPDB1
export GAMEVAULT_PASSWORD="$(cat "$HOME/Library/Application Support/GameVault/gamevault_app")"
exec .venv/bin/python -B backend/tests/check_app.py
