#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if [ "${1:-}" != "--skip-build" ]; then swift build -c release --product AfterCopy; fi
app=".build/AfterCopy.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
Scripts/icon.sh
cp .build/AfterCopy.icns "$app/Resources/AfterCopy.icns"
cp LICENSE "$app/Resources/LICENSE"
cp .build/release/AfterCopy "$app/MacOS/"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AfterCopy.icns</string>
<key>CFBundleName</key><string>AfterCopy</string>
<key>CFBundleExecutable</key><string>AfterCopy</string>
<key>CFBundleIdentifier</key><string>local.AfterCopy</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -lint "$app/Info.plist"
codesign --force --sign - --entitlements Config/AfterCopy.entitlements .build/AfterCopy.app
Scripts/check-sandbox.sh
touch .build/AfterCopy.app
