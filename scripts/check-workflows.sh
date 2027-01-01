#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
set -euo pipefail

# Pinned actionlint, checksum-verified.
VERSION="1.7.7"
SHA256="023070a287cd8cccd71515fedc843f1985bf96c436b7effaecce67290e7e0757"
ARCHIVE="actionlint_${VERSION}_linux_amd64.tar.gz"
URL="https://github.com/rhysd/actionlint/releases/download/v${VERSION}/${ARCHIVE}"
WORKDIR="${TMPDIR:-/tmp}/actionlint-${VERSION}"

mkdir -p "$WORKDIR"
if [ ! -x "$WORKDIR/actionlint" ]; then
  curl -fsSL "$URL" -o "$WORKDIR/$ARCHIVE"
  echo "${SHA256}  $WORKDIR/$ARCHIVE" | sha256sum -c -
  tar -xzf "$WORKDIR/$ARCHIVE" -C "$WORKDIR" actionlint
fi

"$WORKDIR/actionlint" -color

# A version label can be moved to other code. A commit cannot.
if grep -nE '^ *(- )?uses:' .github/workflows/*.yml | grep -vE '@[0-9a-f]{40}( |$)'; then
  echo "Pin these actions to a commit." >&2
  exit 1
fi
# Keys for a whole job are also there for what it downloads, such as Homebrew.
if grep -nE '^ {0,6}[A-Z0-9_]+: .*secrets\.' .github/workflows/testflight.yml; then
  echo "Give these secrets only to the step that needs them." >&2
  exit 1
fi
echo "Workflow guard: OK"
