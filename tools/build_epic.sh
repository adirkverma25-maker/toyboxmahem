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
# Easy Anti-Cheat: the bootstrapper + EasyAntiCheat/ from eac/ (the Developer Portal's Anti-Cheat download),
# Settings.json filled in from eos_credentials.cfg, then the integrity tool hashes the build. The store must
# launch start_protected_game.exe (BuildPatchTool -AppLaunch). Without eac/ the build has no anti-cheat:
# online matches it hosts aren't protected and protected hosts refuse it.
BOOT=$(find eac -name start_protected_game.exe 2>/dev/null | head -1)
if [ -z "$BOOT" ]; then
	echo "NOTE: no Easy Anti-Cheat tools in eac/ (see docs/epic-store.md): building WITHOUT anti-cheat"
else
	KIT=$(dirname "$BOOT")
	[ -d "$KIT/EasyAntiCheat" ] || fail "$KIT has start_protected_game.exe but no EasyAntiCheat folder"
	cp "$BOOT" build/epic/
	cp -r "$KIT/EasyAntiCheat" build/epic/
	# never ship a private key
	find build/epic -iname "*.key" -o -iname "*private*" | while read -r k; do rm -f "$k"; echo "left out $k"; done
	python - build/epic/EasyAntiCheat/Settings.json <<'PY' || fail "couldn't write EasyAntiCheat/Settings.json"
import configparser, json, os, sys
p = sys.argv[1]
cf = configparser.ConfigParser()
cf.read("eos_credentials.cfg", encoding="utf-8")
eos = {k: v.strip().strip('"') for k, v in cf["eos"].items()}
s = json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}
s.update({"title": "Toybox Mayhem", "executable": "ToyboxMayhem.exe", "productid": eos["product_id"],
          "sandboxid": eos["sandbox_id"], "deploymentid": eos["deployment_id"]})
s.setdefault("logo_position", "bottom-left")
s.setdefault("wait_for_game_process_exit", "false")
s.setdefault("hide_bootstrapper", "false")
s.setdefault("hide_gui", "false")
json.dump(s, open(p, "w", encoding="utf-8"), indent=4)
print("EasyAntiCheat/Settings.json:", {k: s[k] for k in ("title", "executable")})
PY
	TOOL=$(find eac -iname "anticheat_integritytool*.exe" 2>/dev/null | head -1)
	[ -n "$TOOL" ] || fail "no anticheat_integritytool*.exe in eac/: the build can't be hashed"
	PID=$(sed -n 's/^product_id="\(.*\)"/\1/p' eos_credentials.cfg)
	echo "Hashing the build with $(basename "$TOOL")..."
	GAME_DIR=$(cygpath -w "$(pwd)/build/epic")
	(cd "$(dirname "$TOOL")" && "./$(basename "$TOOL")" -productid="$PID" -target_game_dir "$GAME_DIR") ||
		fail "the integrity tool failed (its options are in the Anti-Cheat docs / its readme; tools/build_epic.sh runs it)"
fi
rm -f build/ToyboxMayhem-Epic.zip
(cd build/epic && powershell -NoProfile -Command "Compress-Archive -Path * -DestinationPath ../ToyboxMayhem-Epic.zip") || fail "zip failed"
ls -la build/epic build/ToyboxMayhem-Epic.zip
