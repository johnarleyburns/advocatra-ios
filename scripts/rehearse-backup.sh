#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Backs up an invented practice in a simulator, deletes the app, restores, and compares every record and file. On a Mac.
#
#   scripts/rehearse-backup.sh NEW_OUTPUT_DIR
#
# folder: the client folders of iCloud Drive, restored after the app was deleted and installed again.
# locked: the file with a recovery code, restored on another device that never had the code.
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:?a new output folder}"
# Nothing here is ever deleted, and results of an earlier run must not count for this one.
[ ! -e "$output" ] || { echo "$output is there already. Give a new folder." >&2; exit 2; }
mkdir -p "$output/folder/Backups" "$output/locked/Backups"
output="$(cd "$output" && pwd)"
BUNDLE=guru.parso.advocatra
derived="${RUNNER_TEMP:-/tmp}/advocatra-rehearsal"

runtime="$(xcrun simctl list runtimes available -j | python3 -c '
import json, sys
found = [r for r in json.load(sys.stdin)["runtimes"] if r["identifier"].split(".")[-1].startswith("iOS-")]
print(max(found, key=lambda r: [int(n) for n in r["version"].split(".")])["identifier"])')"
type="$(xcrun simctl list runtimes available -j | RUNTIME="$runtime" python3 -c '
import json, os, sys
runtime = next(r for r in json.load(sys.stdin)["runtimes"] if r["identifier"] == os.environ["RUNTIME"])
types = {t["name"]: t["identifier"] for t in runtime["supportedDeviceTypes"]}
print(next(types[n] for n in ["iPhone 18 Pro", "iPhone 17 Pro", "iPhone 17"] if n in types))')"
echo "$runtime, $type"

# Signed to run here, because the Keychain refuses an app that is not.
xcodebuild build -quiet -project Advocatra.xcodeproj -scheme Advocatra -configuration Debug \
    -destination "generic/platform=iOS Simulator" -derivedDataPath "$derived" \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=
app="$derived/Build/Products/Debug-iphonesimulator/Advocatra.app"

# Simulators of our own, so that nothing of another one is touched.
new_device() {
    device="$(xcrun simctl create "$1" "$type" "$runtime")"
    xcrun simctl boot "$device"
    xcrun simctl bootstatus "$device" -b >/dev/null
    xcrun simctl install "$device" "$app"
}

run() { # step, case, locked
    local place="$output/$2"
    xcrun simctl terminate "$device" "$BUNDLE" 2>/dev/null || true
    xcrun simctl launch "$device" "$BUNDLE" -AdvocatraRehearsal "$1" -AdvocatraRehearsalFolder "$place" \
        -AdvocatraRehearsalLocked "$3" -AppleLanguages "(en-US)" -AppleLocale en_US >/dev/null
    local waited=0
    until [ -f "$place/$1.txt" ]; do
        [ "$waited" -lt 240 ] || { echo "$2: $1 did not end" >&2; exit 1; }
        sleep 1
        waited=$((waited + 1))
    done
    echo "$2: $1: $(cat "$place/$1.txt")"
    [ "$(cat "$place/$1.txt")" = ok ]
}

compare() {
    cmp "$output/$1/backup.json" "$output/$1/restore.json"
    cmp "$output/$1/backup.json" "$output/$1/check.json"
    python3 - "$output/$1/check.json" "$1" <<'PY'
import json, sys
found = json.load(open(sys.argv[1]))
counts = {k: len(v) for k, v in found["records"].items() if isinstance(v, list) and v}
print(f"{sys.argv[2]}: the same before and after: {len(found['files'])} files, {counts}")
PY
}

picture() {
    sleep 4
    xcrun simctl io "$device" screenshot "$output/$1/restored.png" >/dev/null
}

new_device "Rehearsal phone"
run backup folder NO
xcrun simctl uninstall "$device" "$BUNDLE"
xcrun simctl install "$device" "$app"
run restore folder NO
run check folder NO
picture folder
compare folder

xcrun simctl uninstall "$device" "$BUNDLE"
xcrun simctl install "$device" "$app"
run backup locked YES
xcrun simctl shutdown "$device"
new_device "New rehearsal phone"
run restore locked YES
run check locked YES
picture locked
compare locked
echo "The rehearsal passed."
