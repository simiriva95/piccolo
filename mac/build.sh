#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="../.build/Piccolo.app"
mkdir -p "$app/Contents/MacOS"
swiftc -O Compress.swift DiscordDrop.swift main.swift -o "$app/Contents/MacOS/Piccolo"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Piccolo</string>
<key>CFBundleName</key><string>Piccolo</string>
<key>CFBundleIdentifier</key><string>local.piccolo.discord</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
