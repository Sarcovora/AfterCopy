#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
bundle=.build/AfterCopy.app
codesign --verify --strict "$bundle"
cmp LICENSE "$bundle/Contents/Resources/LICENSE"
icon=$(plutil -extract CFBundleIconFile raw "$bundle/Contents/Info.plist")
test "$icon" = AfterCopy.icns
sips -g pixelWidth "$bundle/Contents/Resources/$icon" | grep -q "pixelWidth: 1024"
echo "PASS packaged license and 1024px app icon"
# Independently check the embedded signature, including absence of wider grants.
codesign -d --xml --entitlements - "$bundle" | python3 -c '
import plistlib, sys
actual = plistlib.loads(sys.stdin.buffer.read())
expected = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.files.user-selected.read-only": True,
}
if actual != expected:
    sys.exit(f"Unexpected sandbox permissions: {actual}")
print("PASS signed sandbox with only read-only user selection")
'
