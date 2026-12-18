#!/bin/sh
# Build Horde.app with swiftc. No Xcode project (ADR 0005).
#   ./build.sh           build build/Horde.app
#   ./build.sh install   also copy it to ~/Applications, where OmniWM's openApp finds it
set -eu
cd "$(dirname "$0")"
app=build/Horde.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp docs/brand/Horde.icns "$app/Contents/Resources/Horde.icns"
swiftc -O -framework AppKit -o "$app/Contents/MacOS/Horde" Sources/*.swift
codesign --force --sign - "$app"
echo "built $app"

if [ "${1:-}" = install ]; then
    dest="$HOME/Applications/Horde.app"
    osascript -e 'quit app id "com.allank.horde"' >/dev/null 2>&1 || true
    mkdir -p "$HOME/Applications"
    rm -rf "$dest"
    cp -R "$app" "$dest"
    echo "installed $dest (quit any running Horde; open it again or log in)"
fi
