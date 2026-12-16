#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift -module-cache-path "$PWD/.build/icon-cache" Scripts/icon.swift
iconutil --convert icns --output .build/AfterCopy.icns .build/AfterCopy.iconset
