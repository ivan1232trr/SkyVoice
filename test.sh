#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
cd "$(dirname "$0")"
case "$*" in
  "") ;;
  --speech) : "${SKYVOICE_PYTHON:?Set SKYVOICE_PYTHON}" "${SKYVOICE_MODEL:?Set SKYVOICE_MODEL}" ;;
  *) echo "Usage: sh test.sh [--speech]" >&2; exit 2 ;;
esac
tmp=$(mktemp -d)
trap 'if [ -f "$tmp/tests" ]; then unlink "$tmp/tests"; fi; rmdir "$tmp"' EXIT
swiftc -swift-version 5 -parse-as-library -D TESTING -O -target "$(uname -m)-apple-macosx14.0" \
    Sources/*.swift Tests/*.swift -o "$tmp/tests"
"$tmp/tests" "$@"
