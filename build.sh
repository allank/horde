#!/bin/sh
# Build Horde.app with swiftc. No Xcode project (ADR 0005).
set -eu
cd "$(dirname "$0")"
app=build/Horde.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"
swiftc -O -framework AppKit -o "$app/Contents/MacOS/Horde" Sources/*.swift
codesign --force --sign - "$app"
echo "built $app"
