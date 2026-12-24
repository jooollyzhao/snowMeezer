#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .cache
name=snowMeezer
opts=(-swift-version 5 -O -whole-module-optimization -num-threads 6 -module-cache-path "$PWD/.cache" -module-name snowMeezer)
archs=(arm64 x86_64)
if [[ "${1:-}" == "--test" ]]; then
    opts+=(-D DIAGNOSTICS)
    archs=("$(uname -m)")
    name="snowMeezer-Test"
fi
dest="${2:-$PWD/build}"
app="$dest/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
if [[ "${1:-}" == "--test" ]]; then
    /usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier local.miaosnow.test' "$app/Contents/Info.plist"
fi
cp -R Resources/ "$app/Contents/Resources/"
slices=()
for cpu in "${archs[@]}"; do
    echo "building $name ($cpu)"
    slice="$PWD/.cache/$name-$cpu"
    swiftc "${opts[@]}" -target "${cpu}-apple-macos14.0" Sources/*.swift -o "$slice"
    slices+=("$slice")
done
lipo -create "${slices[@]}" -output "$app/Contents/MacOS/snowMeezer"
chmod 755 "$app/Contents/MacOS/snowMeezer"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
lipo -archs "$app/Contents/MacOS/snowMeezer"
echo "$app"
if [[ "${1:-}" == "--release" ]]; then
    zip="$dest/snowMeezer-macOS-Universal.zip"
    for cpu in arm64 x86_64; do
        lipo -archs "$app/Contents/MacOS/snowMeezer" | grep -qw "$cpu"
    done
    ditto -c -k --norsrc --noextattr --noqtn --keepParent "$app" "$zip"
    unzip -tq "$zip"
    shasum -a 256 "$zip"
fi
