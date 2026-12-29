#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# The icon as iOS draws it, in all six appearances, with the tool inside Icon Composer. On a Mac with Xcode.
#
#   scripts/render-icon.sh DIR
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:?a folder is required}"
mkdir -p "$output"
tool="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
test -x "$tool" || { echo "Icon Composer is not in this Xcode: $tool" >&2; exit 1; }
for look in Default Dark ClearLight ClearDark TintedLight TintedDark; do
    "$tool" Advocatra/Resources/AppIcon.icon --export-image --output-file "$output/$look.png" \
        --platform iOS --rendition "$look" --width 1024 --height 1024 --scale 1
done
ls -l "$output"
