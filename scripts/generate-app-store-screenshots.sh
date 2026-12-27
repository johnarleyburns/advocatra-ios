#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# App Store screenshots of the demo practice, from a Debug build, on a Mac.
#
#   scripts/generate-app-store-screenshots.sh --mode iphone|iphone-large|ipad|ipad-landscape --output DIR
#
# ipad-landscape is only for looking at the layout. It is not in the store.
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
if [ "$mode" = ipad-landscape ]; then
    appearances=light
    landscape=YES
    SCREENS="home client client-roadmap matter agreement invoice services entries settings stops education study"
fi
derived="${ADVOCATRA_DERIVED_DATA:-${RUNNER_TEMP:-/tmp}/advocatra-screenshots}"

# The newest device of the size, and the sizes that App Store Connect takes:
# developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
case "$mode" in
    iphone) devices=$'iPhone 18 Pro\niPhone 17 Pro\niPhone 17'; sizes="1206x2622 1179x2556" ;;
    iphone-large) devices=$'iPhone 18 Pro Max\niPhone 17 Pro Max\niPhone 16 Pro Max'; sizes="1320x2868 1290x2796 1260x2736" ;;
    ipad) devices=$'iPad Pro 13-inch (M5)\niPad Pro 13-inch (M4)\niPad Air 13-inch (M4)\niPad Air 13-inch (M3)'; sizes="2064x2752 2048x2732" ;;
    ipad-landscape) devices=$'iPad Pro 13-inch (M5)\niPad Pro 13-inch (M4)\niPad Air 13-inch (M4)\niPad Air 13-inch (M3)'; sizes="2064x2752 2048x2732 2752x2064 2732x2048" ;;
    *) echo "--mode must be iphone, iphone-large or ipad" >&2; exit 2 ;;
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

if [ "$landscape" = YES ]; then
    # simctl cannot turn a device, so the menu of the Simulator does. Demo.turn asks from inside the app as well.
    open -a Simulator --args -CurrentDeviceUDID "$udid" || true
    sleep 10
    osascript -e 'tell application "Simulator" to activate' \
        -e 'tell application "System Events" to key code 123 using command down' || true
    sleep 5
fi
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
        window="$(cat "$marker")"
        echo "$screen: window $window"
        if [ "$landscape" = YES ] && [ "${window%x*}" -le "${window#*x}" ]; then
            echo "The iPad did not turn sideways" >&2
            exit 1
        fi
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
