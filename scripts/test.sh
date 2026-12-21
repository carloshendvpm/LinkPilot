#!/bin/bash
set -euo pipefail
task_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$task_root"
swift run --disable-sandbox LinkPilotChecks
python3 scripts/check-cli.py
python3 scripts/check-localization.py
