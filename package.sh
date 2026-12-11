#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
/bin/bash "$root/build.sh"

version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$root/.build/SSD Health.app/Contents/Info.plist")"
release="$root/.build/release"
stage="$release/dmg-root"
image="$release/SSD-Health-$version-macOS-universal.dmg"
/bin/rm -rf "$stage"
/bin/mkdir -p "$stage"
/usr/bin/ditto "$root/.build/SSD Health.app" "$stage/SSD Health.app"
/bin/ln -s /Applications "$stage/Applications"
/usr/bin/ditto "$root/docs/INSTALL.txt" "$stage/INSTALL.txt"
/usr/bin/hdiutil create -volname "SSD Health $version" -srcfolder "$stage" -ov -format UDZO "$image"
/usr/bin/shasum -a 256 "$image" > "$image.sha256"
printf '%s\n' "$image" "$image.sha256"
