#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Local ad hoc review artifact. Does not install, launch, notarize or upload.
set -eu
cd "$(dirname "$0")"
out=${1:?Provide a new output directory outside the source tree}
mkdir "$out"
stage=$(mktemp -d)
trap 'if [ -L "$stage/Applications" ]; then unlink "$stage/Applications"; fi; rmdir "$stage" 2>/dev/null || true' EXIT
sh build.sh "$out"
mv "$out/SkyVoice.app" "$stage/"
ln -s /Applications "$stage/Applications"
cp README.md THIRD_PARTY_NOTICES.md RUNTIME.md LICENSE download-ryan.sh "$stage/"
name="SkyVoice-0.5-$(uname -m)-review"
if hdiutil create -quiet -fs HFS+ -volname "SkyVoice Review" -srcfolder "$stage" -format UDZO "$out/$name.dmg"; then
    hdiutil verify "$out/$name.dmg"
else
    echo 'Disk images unavailable. Creating a review ZIP instead.' >&2
    unlink "$stage/Applications"
    ditto -c -k --keepParent "$stage/SkyVoice.app" "$out/$name.zip"
    unzip -t "$out/$name.zip"
fi
mv "$stage/SkyVoice.app" "$out/"
for f in README.md THIRD_PARTY_NOTICES.md RUNTIME.md LICENSE download-ryan.sh; do unlink "$stage/$f"; done
codesign --verify --deep --strict --verbose "$out/SkyVoice.app"
