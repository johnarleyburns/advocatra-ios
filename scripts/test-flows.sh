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
status=0
xcodebuild test -project Advocatra.xcodeproj -scheme AdvocatraAudit \
    -destination "platform=iOS Simulator,name=iPhone 18 Pro,OS=latest" -only-testing:AdvocatraAudit/SigningFlow \
    -parallel-testing-enabled NO -resultBundlePath "$output/flows.xcresult" CODE_SIGNING_ALLOWED=NO > "$output/flows.log" 2>&1 || status=$?
grep -E "error:|Executed .* tests|\*\* TEST" "$output/flows.log" | sort -u || true
xcrun xcresulttool export attachments --path "$output/flows.xcresult" --output-path "$output/pictures" || true
exit "$status"
