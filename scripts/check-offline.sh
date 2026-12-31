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
# Safari's own view shows public pages (owner, 2026-12-28). One file opens it, so that one file can be read.
others="$(grep -RlE 'SafariServices|SFSafariViewController' Advocatra AdvocatraCore AdvocatraForms AdvocatraStorage AdvocatraViews \
    --include='*.swift' | grep -v '^Advocatra/Features/Lookup/SourceLinks.swift$' || true)"
if [ -n "$others" ]; then
    echo "Offline guard: only SourceLinks.swift may open Safari's view" >&2
    printf '%s\n' "$others" >&2
    exit 1
fi
# Tips go through the App Store (owner, 2026-12-29), and nothing else may depend on them.
shops="$(grep -RlE 'import StoreKit' Advocatra AdvocatraCore AdvocatraForms AdvocatraStorage AdvocatraViews \
    --include='*.swift' | grep -v '^Advocatra/Features/Support/TipJar.swift$' || true)"
if [ -n "$shops" ]; then
    echo "Offline guard: only TipJar.swift may use StoreKit" >&2
    printf '%s\n' "$shops" >&2
    exit 1
fi
# Mail and Messages send what the person reads first (owner, 2026-12-29 and 2026-12-30). One file each opens them.
mail="$(grep -RlE 'import MessageUI' Advocatra AdvocatraCore AdvocatraForms AdvocatraStorage AdvocatraViews \
    --include='*.swift' | grep -vE '^Advocatra/Features/Signing/(EmailToSignView|TextToClient).swift$' || true)"
if [ -n "$mail" ]; then
    echo "Offline guard: only EmailToSignView.swift may open Mail, and TextToClient.swift Messages" >&2
    printf '%s\n' "$mail" >&2
    exit 1
fi
echo "Offline guard: OK"
