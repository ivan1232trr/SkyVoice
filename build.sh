#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
cd "$(dirname "$0")"
out=${1:-build}
app="$out/SkyVoice.app"
if [ -e "$app" ] || [ -L "$app" ] || [ -e "$out/SkyVoice.iconset" ] || [ -L "$out/SkyVoice.iconset" ]; then
    echo "Choose a fresh output folder. Existing app left intact." >&2
    exit 1
fi
plutil -lint Info.plist
mkdir -p "$app/Contents/MacOS"
swiftc -swift-version 5 -parse-as-library -O -target "$(uname -m)-apple-macosx14.0" \
    Sources/*.swift -o "$app/Contents/MacOS/SkyVoice"
cp Info.plist "$app/Contents/"
resources="$app/Contents/Resources"
mkdir -p "$resources" "$out/SkyVoice.iconset"
swift Assets/Icon.swift "$out/SkyVoice.iconset"
iconutil -c icns "$out/SkyVoice.iconset" -o "$resources/SkyVoice.icns"
cp LICENSE THIRD_PARTY_NOTICES.md RUNTIME.md "$resources/"
python3 assemble.py "${SKYVOICE_INPUTS:-../Inputs}" "$app/Contents"
codesign --sign - --force "$app"
codesign --verify --strict --verbose "$app"
