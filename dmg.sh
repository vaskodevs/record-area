#!/bin/bash
# Makes "dist/Record-Area.dmg": the app and a shortcut to Applications. Nothing is installed.
set -e
cd "$(dirname "$0")"
F="$(mktemp -d)"
./build.sh "$F" >/dev/null
ln -s /Applications "$F/Applications"
mkdir -p dist
hdiutil create -ov -volname "Record Area" -srcfolder "$F" -format UDZO "dist/Record-Area.dmg" 2>&1 | grep -v deprecated || true
hdiutil verify -quiet "dist/Record-Area.dmg"
echo "Made: dist/Record-Area.dmg"
