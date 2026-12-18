#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
app=${1:-/Applications/SkyVoice.app}
tool="$app/Contents/MacOS/SkyVoice"
if [ ! -x "$tool" ] || [ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" != "local.skyvoice.armreview" ]; then
    echo "Pass the path of the trusted SkyVoice Voices app bundle." >&2
    exit 2
fi
exec "$tool" --download-ryan
