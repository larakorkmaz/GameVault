#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v docker >/dev/null || { echo "Install and open Docker Desktop."; exit 1; }
docker info >/dev/null
PYTHON=${PYTHON:-python3}
"$PYTHON" -c 'import sys; assert sys.version_info >= (3,11), "Use Python 3.11 or later"'
"$PYTHON" -m venv .venv
.venv/bin/python -m pip install -r backend/requirements.txt
.venv/bin/python scripts/oracle.py create
echo "Ready. Run ./start.sh"
