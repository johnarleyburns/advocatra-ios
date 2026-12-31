#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Taps through what has gone wrong before, on a simulator with the demo practice. On a Mac.
#
#   scripts/test-flows.sh NEW_OUTPUT_DIR
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:?a new output folder}"
[ ! -e "$output" ] || { echo "$output is there already. Give a new folder." >&2; exit 2; }
mkdir -p "$output"
xcodegen generate --spec project-audit.yml
# Started beforehand: the test runner gives up on a simulator that is still waking up.
udid="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = json.load(sys.stdin)["devices"]
key = lambda r: [int(n) for n in r.split("iOS-")[-1].split("-") if n.isdigit()]
for name in ["iPhone 18 Pro", "iPhone 17 Pro", "iPhone 17"]:
    for runtime in sorted((r for r in found if "iOS-" in r), key=key, reverse=True):
        for device in found[runtime]:
            if device["name"] == name:
                print(device["udid"]); raise SystemExit
raise SystemExit("No iPhone simulator")')"
xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null
status=0
xcodebuild test -project Advocatra.xcodeproj -scheme AdvocatraAudit \
    -destination "platform=iOS Simulator,id=$udid" -retry-tests-on-failure -test-iterations 2 -only-testing:AdvocatraAudit/SigningFlow \
    -parallel-testing-enabled NO -resultBundlePath "$output/flows.xcresult" CODE_SIGNING_ALLOWED=NO > "$output/flows.log" 2>&1 || status=$?
grep -E "error:|Executed .* tests|\*\* TEST" "$output/flows.log" | sort -u || true
xcrun xcresulttool export attachments --path "$output/flows.xcresult" --output-path "$output/pictures" || true
exit "$status"
