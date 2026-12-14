#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="../.build/Piccolo.app"
mkdir -p "$app/Contents/MacOS"
for arch in arm64 x86_64; do
    swiftc -target "$arch-apple-macos13.0" -O Compress.swift DiscordDrop.swift DiscordPaste.swift main.swift -o "../.build/Piccolo-$arch"
done
lipo -create ../.build/Piccolo-arm64 ../.build/Piccolo-x86_64 -output "$app/Contents/MacOS/Piccolo"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Piccolo</string>
<key>CFBundleName</key><string>Piccolo</string>
<key>CFBundleIdentifier</key><string>local.piccolo.discord</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
