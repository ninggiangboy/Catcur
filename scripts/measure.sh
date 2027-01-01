#!/bin/sh
# Measures CPU, memory and frame time in the three states, with a scripted pointer.
# Usage: measure.sh [seconds per state]. Needs the app from build-app.sh; the cat appears on screen while it runs.
set -eu
cd "$(dirname "$0")/.."
seconds=${1:-60}
app="${CATCUR_BUILD_DIR:-build}/Catcur.app"
bin="$app/Contents/MacOS/Catcur"
[ -x "$bin" ] || { echo "run scripts/build-app.sh first" >&2; exit 1; }

echo "$(sysctl -n machdep.cpu.brand_string), macOS $(sw_vers -productVersion), ${seconds}s per state, $(date +%F)"
for mode in sleeping sitting running; do
    CATCUR_BENCH=$mode CATCUR_BENCH_SECONDS=$seconds "$bin"
done
echo "app size: $(du -sk "$app" | awk '{printf "%.2f MB", $1/1024}')"
