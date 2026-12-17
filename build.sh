#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/build/Repli.app"

cd "$ROOT"
swift build --configuration release
BIN_DIR="$(swift build --configuration release --show-bin-path)"

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Repli" "$APP/Contents/MacOS/Repli"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

xcrun swiftc -O -parse-as-library \
    "$ROOT/Sources/Repli/BrandArtwork.swift" \
    "$ROOT/Tools/MakeIcon.swift" \
    -o "$ROOT/.build/make-icon"
"$ROOT/.build/make-icon" "$ROOT/.build/Repli.iconset"
iconutil -c icns "$ROOT/.build/Repli.iconset" \
    -o "$APP/Contents/Resources/Repli.icns"

plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - --identifier com.sambolduc.repli "$APP"
codesign --verify --strict "$APP"

printf '\nApp prête : %s\n' "$APP"
printf 'Pour la lancer : open "%s"\n' "$APP"
