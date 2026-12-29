#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare direct desktop imports against the staged and repository AppKit.
set -euo pipefail
export LC_ALL=C
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
partial=${1:-$root/build/responder/AppKit.framework/Versions/C/AppKit}
reference=$stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit
nm=${LLVM_NM:-llvm-nm}
work=$(mktemp -d "${TMPDIR:-/tmp}/pears-appkit-imports.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

test -f "$partial" && test -f "$reference"
"$nm" -g --defined-only "$reference" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/reference"
"$nm" -g --defined-only "$partial" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/partial"

for app in Dock Finder; do
    binary="$stage/System/Library/CoreServices/$app.app/Contents/MacOS/$app"
    test -f "$binary"
    "$nm" -u "$binary" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/imports"
    comm -12 "$work/reference" "$work/imports" > "$work/appkit"
    comm -23 "$work/appkit" "$work/partial" > "$work/missing"
    printf '%s: %s imports also exported by staged AppKit; %s absent from partial\n' \
        "$app" "$(wc -l < "$work/appkit")" "$(wc -l < "$work/missing")"
    cat "$work/missing"
done
printf '%s\n' 'Name overlap is not binding attribution; selectors, weak/dynamic lookup and behavior are excluded.'
