#!/bin/sh
# Builds the universal app and packages it as a DMG.
#
# For a release, set both of these. Credentials stay in the keychain, never in the repository.
#   CATCUR_SIGN_IDENTITY   "Developer ID Application: Name (TEAMID)"
#   CATCUR_NOTARY_PROFILE  a profile saved with `xcrun notarytool store-credentials`
# Without them the DMG is signed locally only, and Gatekeeper will block it on other Macs.
set -eu
cd "$(dirname "$0")/.."

identity=${CATCUR_SIGN_IDENTITY:-}
profile=${CATCUR_NOTARY_PROFILE:-}
case "$identity" in
    "" | "Developer ID Application:"*) ;;
    *) echo "CATCUR_SIGN_IDENTITY must be a Developer ID Application certificate" >&2; exit 1 ;;
esac
if [ -n "$profile" ] && [ -z "$identity" ]; then
    echo "CATCUR_NOTARY_PROFILE needs CATCUR_SIGN_IDENTITY" >&2
    exit 1
fi

out="${CATCUR_BUILD_DIR:-build}"
scripts/build-app.sh --universal

app="$out/Catcur.app"
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
dmg="$out/Catcur-$version.dmg"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"
rm -f "$dmg"
hdiutil create -quiet -volname Catcur -srcfolder "$stage" -format UDZO "$dmg"

if [ -n "$identity" ]; then
    codesign --timestamp --sign "$identity" "$dmg"
fi
if [ -n "$profile" ]; then
    xcrun notarytool submit "$dmg" --keychain-profile "$profile" --wait
    xcrun stapler staple "$dmg"
    spctl --assess --type open --context context:primary-signature --verbose "$dmg"
    echo "signed and notarized: $dmg"
else
    echo "NOT notarized, do not share: $dmg"
fi
