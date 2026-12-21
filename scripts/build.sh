#!/bin/bash
set -euo pipefail
task_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$task_root"
# Universal by default; set LINKPILOT_ARCHS="arm64" for a faster local build.
task_arch_flags=()
for task_arch in ${LINKPILOT_ARCHS:-arm64 x86_64}; do task_arch_flags+=(--arch "$task_arch"); done
swift build -c release --product LinkPilot --disable-sandbox "${task_arch_flags[@]}"
task_bin="$(swift build -c release --show-bin-path --disable-sandbox "${task_arch_flags[@]}")"
task_app="$task_root/dist/LinkPilot.app"
rm -rf "$task_app"
mkdir -p "$task_app/Contents/MacOS" "$task_app/Contents/Resources"
cp "$task_bin/LinkPilot" "$task_app/Contents/MacOS/LinkPilot"
cp Resources/Info.plist "$task_app/Contents/Info.plist"
for task_lproj in Resources/*.lproj; do cp -R "$task_lproj" "$task_app/Contents/Resources/"; done
if [ ! -f dist/AppIcon.icns ] || [ scripts/make-icon.swift -nt dist/AppIcon.icns ]; then
    swift scripts/make-icon.swift "$task_root/dist/AppIcon.iconset"
    iconutil -c icns "$task_root/dist/AppIcon.iconset" -o dist/AppIcon.icns
fi
cp dist/AppIcon.icns "$task_app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$task_app"
codesign --verify --strict "$task_app"
python3 scripts/check-bundle.py "$task_app"
printf 'App ready: %s (%s)\n' "$task_app" "$(lipo -archs "$task_app/Contents/MacOS/LinkPilot")"
