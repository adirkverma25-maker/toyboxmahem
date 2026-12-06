#!/bin/sh
# Export the Epic Games Store build: build/epic/ (ToyboxMayhem.exe + the EOS libraries) and build/ToyboxMayhem-Epic.zip.
#   sh tools/build_epic.sh
# Upload the build/epic folder with Epic's BuildPatchTool (docs/epic-store.md has the command).
# Needs eos_credentials.cfg (git-ignored) filled in from the Developer Portal and the EOSG addon in
# addons/epic-online-services-godot. The GitHub installer (tools/build_installer.sh) never contains either.
GD="${GODOT:-/c/Users/adive/Downloads/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe}"
cd "$(dirname "$0")/.." || exit 1
fail() { echo "$1"; exit 1; }
[ -f eos_credentials.cfg ] || fail "eos_credentials.cfg is missing: copy eos_credentials.cfg.example and fill it in"
for k in product_id sandbox_id deployment_id client_id client_secret; do
	grep -qE "^$k=\"[^\"]+\"" eos_credentials.cfg || fail "eos_credentials.cfg: $k is empty"
done
[ -f addons/epic-online-services-godot/eosg.gdextension ] || fail "the EOSG addon isn't in addons/epic-online-services-godot"
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
rm -rf build/epic
mkdir -p build/epic
echo "Exporting Toybox Mayhem $VERSION for the Epic Games Store..."
"$GD" --headless --path . --export-release "Epic Windows" build/epic/ToyboxMayhem.exe 2>&1 | grep -iE "error|warning: .*export" | head -20
[ -f build/epic/ToyboxMayhem.exe ] || fail "Export failed"
for f in EOSSDK-Win64-Shipping.dll libeosg.windows.template_release.x86_64.dll; do
	[ -f "build/epic/$f" ] || fail "build/epic/$f is missing: EOS won't load"
done
rm -f build/ToyboxMayhem-Epic.zip
(cd build/epic && powershell -NoProfile -Command "Compress-Archive -Path * -DestinationPath ../ToyboxMayhem-Epic.zip") || fail "zip failed"
ls -la build/epic build/ToyboxMayhem-Epic.zip
