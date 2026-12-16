#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
iconset=.build/AfterCopy.iconset
mkdir -p "$iconset"
for points in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((points * scale))
        suffix=""
        if [ "$scale" = 2 ]; then suffix="@2x"; fi
        sips -z "$pixels" "$pixels" Assets/AfterCopy.png \
            --out "$iconset/icon_${points}x${points}${suffix}.png" >/dev/null
    done
done
iconutil --convert icns --output .build/AfterCopy.icns "$iconset"
