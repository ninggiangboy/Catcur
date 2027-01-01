#!/bin/sh
# Assembles Catcur.app. Usage: build-app.sh [--universal]
# CATCUR_BUILD_DIR changes the output folder (default: build).
# CATCUR_SIGN_IDENTITY signs with that certificate and the hardened runtime; the default is a local signature.
set -eu
cd "$(dirname "$0")/.."

arch=""
if [ "${1:-}" = "--universal" ]; then arch="--arch arm64 --arch x86_64"; fi

# shellcheck disable=SC2086
swift build -c release $arch
# shellcheck disable=SC2086
bin=$(swift build -c release $arch --show-bin-path)

app="${CATCUR_BUILD_DIR:-build}/Catcur.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Sounds"
cp "$bin/Catcur" "$app/Contents/MacOS/Catcur"
strip -x "$app/Contents/MacOS/Catcur"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp -R Resources/en.lproj Resources/vi.lproj "$app/Contents/Resources/"
find Resources/Sounds -type f ! -name README.md -exec cp {} "$app/Contents/Resources/Sounds/" \;
scripts/render-icon.sh "$app/Contents/MacOS/Catcur" "$app/Contents/Resources/AppIcon.icns"

if [ -n "${CATCUR_SIGN_IDENTITY:-}" ]; then
    codesign --force --options runtime --timestamp --sign "$CATCUR_SIGN_IDENTITY" "$app"
else
    codesign --force --sign - "$app"
fi
codesign --verify --deep --strict "$app"
echo "built $app"
