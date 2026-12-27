#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
# Client files never leave the phone by themselves, so the app has no
# networking code outside AssistantTransport.swift. A link that opens Safari is fine.
set -euo pipefail
cd "${CI_VALIDATE_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"

matches="$(
    grep -REn 'URLSession|URLRequest|NWConnection|import (Network|CloudKit|WebKit)\b|CFStream' \
        Advocatra AdvocatraCore AdvocatraForms AdvocatraStorage AdvocatraViews --include='*.swift' |
        grep -v '^Advocatra/Features/Assistant/AssistantTransport.swift:' || true
)"
if [ -n "$matches" ]; then
    echo "Offline guard: only AssistantTransport.swift may use the network (docs/PLAN.md)" >&2
    printf '%s\n' "$matches" >&2
    exit 1
fi
echo "Offline guard: OK"
