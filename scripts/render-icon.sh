#!/bin/sh
# Renders the app icon from the cat drawing code. Usage: render-icon.sh <Catcur binary> <output.icns>
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$1" --render-icon "$work/AppIcon.iconset"
iconutil -c icns "$work/AppIcon.iconset" -o "$2"
