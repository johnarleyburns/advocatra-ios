#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Apple's accessibility audit of every screen, on a simulator. On a Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate --spec project-audit.yml
udid="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = json.load(sys.stdin)["devices"]
names = ["iPhone 18 Pro", "iPhone 17 Pro", "iPhone 17"]
key = lambda r: [int(n) for n in r.split("iOS-")[-1].split("-") if n.isdigit()]
for name in names:
    for runtime in sorted((r for r in found if "iOS-" in r), key=key, reverse=True):
        for device in found[runtime]:
            if device["name"] == name:
                print(device["udid"]); raise SystemExit
raise SystemExit("No iPhone simulator")')"
xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl ui "$udid" increase_contrast enabled
log="${RUNNER_TEMP:-/tmp}/audit.log"
status=0
xcodebuild test -project Advocatra.xcodeproj -scheme AdvocatraAudit -destination "platform=iOS Simulator,id=$udid" \
    -only-testing:AdvocatraAudit/AccessibilityAudit -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO > "$log" 2>&1 || status=$?
grep -E "^AUDIT |^AUDIT-IGNORED|error:|Executed .* tests|\*\* TEST" "$log" | sort -u || true
echo "Screens audited: $(grep -c '^AUDITED' "$log") of 80"
exit "$status"
