#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
exec .venv/bin/python -B backend/demo.py "${1:-alexgamer}"
