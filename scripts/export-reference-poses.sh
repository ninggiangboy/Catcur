#!/bin/sh
# Records what catcur.js produces, so the Swift port can be compared number by number.
set -eu
cd "$(dirname "$0")/.."
jsc=/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Helpers/jsc
out=Tests/CatcurCoreTests/Fixtures/reference.json
"$jsc" -e 'var window = this;' docs/design/source/catcur.js scripts/export-reference.js > "$out"
echo "wrote $out ($(wc -c < "$out" | tr -d ' ') bytes)"
