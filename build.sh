#!/bin/bash
# Builds "Record Area.app" and installs it into /Applications (or into the folder given as the first argument).
set -e
cd "$(dirname "$0")"
T="$(mktemp -d)/Record Area.app"
A="$T/Contents"
mkdir -p "$A/MacOS" "$A/Resources"
# the icon, from icon.png (drawn by icon.py)
I="$(mktemp -d)/icon.iconset"; mkdir "$I"
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "$I/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) icon.png --out "$I/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$I" -o "$A/Resources/icon.icns"
cat > "$A/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Record Area</string>
<key>CFBundleIdentifier</key><string>dev.vasko.record-area</string>
<key>CFBundleExecutable</key><string>record-area</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
# one app for both kinds of Mac: Apple chips (arm64) and Intel (x86_64)
B="$(mktemp -d)"
swiftc -O -target arm64-apple-macos14 main.swift Model.swift Panel.swift -o "$B/arm64" & P=$!
swiftc -O -target x86_64-apple-macos14 main.swift Model.swift Panel.swift -o "$B/x86_64"
wait $P
lipo -create "$B/arm64" "$B/x86_64" -output "$A/MacOS/record-area"
codesign --force -s - "$T"
D="${1:-/Applications}/Record Area.app"
mkdir -p "$D"
rsync -a --delete "$T/" "$D/"
echo "Installed: $D"
