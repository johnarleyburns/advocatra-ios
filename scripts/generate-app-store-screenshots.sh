#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# App Store screenshots of the demo practice, from a Debug build, on a Mac.
#
#   scripts/generate-app-store-screenshots.sh --mode iphone|iphone-large|ipad|ipad-landscape|ipad-mini|ipad-mini-landscape --output DIR
#
# The -landscape modes draw the app at the size of an iPad on its side. They and ipad-mini are only for looking at
# the layout.
#
# One simulator per run: several on one runner can crash the simulator service.
# Light and dark are both captured. The app is started with
# `-AdvocatraDemo <screen>` and writes Documents/demo-ready once it shows.
set -euo pipefail
cd "$(dirname "$0")/.."

mode=iphone
output=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --mode) mode="$2"; shift 2 ;;
        --output) output="$2"; shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done
test -n "$output" || { echo "--output is required" >&2; exit 2; }
mkdir -p "$output"

BUNDLE=guru.parso.advocatra
SCREENS="home roadmap client client-roadmap matter form letter agreement invoice services entries filled guide new-matter settings sources backup stops matter-roadmap every-stop study education course"
appearances="light dark"
landscape=NO
case "$mode" in *-landscape) landscape=YES ;; esac
case "$mode" in
    ipad-landscape | ipad-mini*)
        appearances=light
        SCREENS="home client client-roadmap matter agreement invoice services entries education study"
        ;;
esac
# Sheets come up at the size of the real window, so sideways they would show nothing new.
[ "$mode" = ipad-mini ] && SCREENS="$SCREENS form settings new-matter stops"
derived="${ADVOCATRA_DERIVED_DATA:-${RUNNER_TEMP:-/tmp}/advocatra-screenshots}"

# The newest device of the size, and the sizes that App Store Connect takes:
# developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
case "$mode" in
    iphone) devices=$'iPhone 18 Pro\niPhone 17 Pro\niPhone 17'; sizes="1206x2622 1179x2556" ;;
    iphone-large) devices=$'iPhone 18 Pro Max\niPhone 17 Pro Max\niPhone 16 Pro Max'; sizes="1320x2868 1290x2796 1260x2736" ;;
    ipad) devices=$'iPad Pro 13-inch (M5)\niPad Pro 13-inch (M4)\niPad Air 13-inch (M4)\niPad Air 13-inch (M3)'; sizes="2064x2752 2048x2732" ;;
    ipad-landscape) devices=$'iPad Pro 13-inch (M5)\niPad Pro 13-inch (M4)\niPad Air 13-inch (M4)\niPad Air 13-inch (M3)'; sizes="2064x2752 2048x2732" ;;
    ipad-mini | ipad-mini-landscape) devices=$'iPad mini (A17 Pro)\niPad mini (6th generation)'; sizes="1488x2266" ;;
    *) echo "unknown mode: $mode" >&2; exit 2 ;;
esac

udid="$(DEVICES="$devices" python3 - <<'PY'
import json, os, subprocess
found = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))["devices"]
# Some runtimes carry a device name, so only the numbers count.
key = lambda runtime: [int(n) for n in runtime.split("iOS-")[-1].split("-") if n.isdigit()]
runtimes = sorted((r for r in found if "iOS-" in r), key=key, reverse=True)
for name in os.environ["DEVICES"].splitlines():
    for runtime in runtimes:
        for device in found[runtime]:
            if device["name"] == name:
                print(device["udid"])
                raise SystemExit
PY
)"
if [ -z "$udid" ]; then
    echo "No simulator for $mode. Available:" >&2
    xcrun simctl list devices available >&2
    exit 1
fi
xcrun simctl list devices | grep "$udid"

xcodebuild build -quiet \
    -project Advocatra.xcodeproj -scheme Advocatra -configuration Debug \
    -destination "platform=iOS Simulator,id=$udid" -derivedDataPath "$derived" CODE_SIGNING_ALLOWED=NO

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b
# The day of the demo practice, which iPad shows, at 9:41 on this machine's clock.
clock="2027-03-08T09:41:00.000$(date +%z | sed 's/..$/:&/')"
xcrun simctl status_bar "$udid" override --time "$clock" --batteryState charged --batteryLevel 100 \
    --wifiBars 3 --cellularBars 4 || true
xcrun simctl uninstall "$udid" "$BUNDLE" 2>/dev/null || true
xcrun simctl install "$udid" "$derived/Build/Products/Debug-iphonesimulator/Advocatra.app"
marker="$(xcrun simctl get_app_container "$udid" "$BUNDLE" data)/Documents/demo-ready"

for appearance in $appearances; do
    xcrun simctl ui "$udid" appearance "$appearance"
    prefix="$mode"
    [ "$appearance" = dark ] && prefix="$mode-dark"
    for screen in $SCREENS; do
        xcrun simctl terminate "$udid" "$BUNDLE" 2>/dev/null || true
        rm -f "$marker"
        xcrun simctl launch "$udid" "$BUNDLE" -AdvocatraDemo "$screen" \
            -AdvocatraDemoLandscape "$landscape" -AppleLanguages "(en-US)" \
            -AppleLocale en_US >/dev/null
        waited=0
        until [ -f "$marker" ]; do
            if [ "$waited" -ge 90 ]; then
                echo "$screen did not appear within 90 seconds" >&2
                exit 1
            fi
            sleep 1
            waited=$((waited + 1))
        done
        file="$output/$prefix-$screen.png"
        xcrun simctl io "$udid" screenshot --type=png --mask=ignored "$file" >/dev/null
        size="$(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/ {print $2}' | paste -sd x -)"
        case " $sizes " in
            *" $size "*) echo "Captured $prefix-$screen.png ($size)" ;;
            *) echo "$prefix-$screen.png is $size, and App Store Connect wants one of: $sizes" >&2; exit 1 ;;
        esac
    done
done

xcrun swift scripts/flatten-png.swift "$output/$mode"-*.png
for file in "$output/$mode"-*.png; do
    if sips -g hasAlpha "$file" | grep -q 'hasAlpha: yes'; then
        echo "$file still has an alpha channel" >&2
        exit 1
    fi
done
