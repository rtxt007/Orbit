#!/usr/bin/env bash
set -euo pipefail
runtime="${1:-Runtime}"
found=0
while IFS= read -r -d '' framework; do
    name="$(basename "$framework" .framework)"
    binary="$framework/$name"
    test -f "$binary"
    lipo -verify_arch arm64 "$binary"
    xcrun vtool -show-build "$binary"
    otool -L "$binary"
    found=$((found+1))
done < <(find "$runtime/Frameworks" -maxdepth 1 -type d -name '*.framework' -print0)
test "$found" -gt 0
# The logs expose actual install names/platforms. The initial hosted run is a probe:
# unresolved @rpath dependencies or non-iOS slices are blockers to repair, not successful embedding.
