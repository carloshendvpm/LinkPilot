#!/bin/bash
set -euo pipefail
task_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$task_root"
swift build -c release --product LinkPilot --disable-sandbox --build-system native
task_app="$task_root/dist/LinkPilot.app"
mkdir -p "$task_app/Contents/MacOS" "$task_app/Contents/Resources"
task_bin="$(swift build -c release --show-bin-path --disable-sandbox --build-system native)"
cp "$task_bin/LinkPilot" "$task_app/Contents/MacOS/LinkPilot"
cp Resources/Info.plist "$task_app/Contents/Info.plist"
if [ ! -f "$task_app/Contents/Resources/AppIcon.icns" ] || [ scripts/make-icon.swift -nt "$task_app/Contents/Resources/AppIcon.icns" ]; then
    swift scripts/make-icon.swift "$task_root/dist/AppIcon.iconset"
    iconutil -c icns "$task_root/dist/AppIcon.iconset" -o "$task_app/Contents/Resources/AppIcon.icns"
fi
codesign --force --sign - "$task_app"
codesign --verify --strict "$task_app"
python3 scripts/check-bundle.py "$task_app"
printf 'App pronto: %s\n' "$task_app"
