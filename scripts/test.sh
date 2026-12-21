#!/bin/bash
set -euo pipefail
task_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$task_root"
swift run --disable-sandbox --build-system native LinkPilotChecks
python3 scripts/check-cli.py
