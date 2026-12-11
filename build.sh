#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
build="$root/.build"
bundle="$build/SSD Health.app"
contents="$bundle/Contents"
sdk="$(/usr/bin/xcrun --sdk macosx --show-sdk-path)"

architectures=(arm64 x86_64)
binaries=()
/bin/mkdir -p "$build/modules" "$build/architectures" "$contents/MacOS" "$contents/Resources"
for architecture in "${architectures[@]}"; do
    target="$architecture-apple-macos14.0"
    arch_dir="$build/architectures/$architecture"
    /bin/mkdir -p "$arch_dir"
    export CLANG_MODULE_CACHE_PATH="$build/modules/$architecture"
    /usr/bin/xcrun clang -isysroot "$sdk" -target "$target" -std=c17 -O2 -Wall -Wextra -Werror \
        -c "$root/NVMeHealth.c" -o "$arch_dir/NVMeHealth.o"
    /usr/bin/xcrun swiftc -sdk "$sdk" -target "$target" -swift-version 6 -O \
        -module-name SSDHealth -module-cache-path "$build/modules/$architecture" \
        -import-objc-header "$root/NVMeHealth.h" \
        "$root/AppMain.swift" "$root/AppLocalization.swift" "$root/HealthView.swift" "$root/SSDReport.swift" "$root/StorageReport.swift" \
        "$arch_dir/NVMeHealth.o" \
        -framework IOKit -framework CoreFoundation -o "$arch_dir/SSDHealth"
    binaries+=("$arch_dir/SSDHealth")
done
/usr/bin/xcrun lipo -create "${binaries[@]}" -output "$contents/MacOS/SSDHealth"
/bin/cp "$root/Info.plist" "$contents/Info.plist"
/usr/bin/xcrun swiftc -sdk "$sdk" -target "arm64-apple-macos14.0" -O -module-cache-path "$build/modules/arm64" \
    "$root/MakeIcon.swift" -o "$build/make-icon"
"$build/make-icon" "$contents/Resources/SSDHealth.icns"
for localization in "$root"/Resources/*.lproj; do
    /bin/cp -R "$localization" "$contents/Resources/"
done
/usr/bin/plutil -lint "$contents/Info.plist"
/usr/bin/codesign --force --sign - --timestamp=none --options runtime "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
printf '%s\n' "$bundle"
