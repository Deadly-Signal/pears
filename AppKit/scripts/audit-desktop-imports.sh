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
objdump=${LLVM_OBJDUMP:-llvm-objdump}
work=$(mktemp -d "${TMPDIR:-/tmp}/pears-appkit-imports.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

test -f "$partial" && test -f "$reference"
"$nm" -g --defined-only "$reference" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/reference"
"$nm" -g --defined-only "$partial" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/partial"

# A framework's public symbol surface includes each LC_REEXPORT_DYLIB target.
# Resolve those install names first from the target stage, then from the build
# script's isolated reexport sysroot. Never count a missing dependency as present.
partial_root=$(cd "$(dirname "$partial")/../../.." && pwd)
"$objdump" --macho --private-headers "$partial" | awk '
    /cmd LC_REEXPORT_DYLIB/ { pending = 1; next }
    pending && /name / {
        sub(/^.*name /, "")
        sub(/ \(offset .*$/, "")
        print
        pending = 0
    }
' | LC_ALL=C sort -u > "$work/reexports"
while IFS= read -r install_name; do
    [[ -n "$install_name" ]] || continue
    dependency="$stage$install_name"
    if [[ ! -f "$dependency" ]]; then
        dependency="$partial_root/reexport-sysroot$install_name"
    fi
    if [[ ! -f "$dependency" && "$install_name" == */UIFoundation ]]; then
        dependency=${APPKIT_UIFOUNDATION_DYLIB:-}
    fi
    if [[ -f "$dependency" ]]; then
        "$nm" -g --defined-only "$dependency" |
            awk '{print $NF}' >> "$work/partial"
    else
        printf 'note: unable to inspect partial reexport %s\n' "$install_name" >&2
    fi
done < "$work/reexports"
LC_ALL=C sort -u "$work/partial" -o "$work/partial"

for app in Dock Finder; do
    binary="$stage/System/Library/CoreServices/$app.app/Contents/MacOS/$app"
    test -f "$binary"
    "$nm" -u "$binary" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/imports"
    comm -12 "$work/reference" "$work/imports" > "$work/appkit"
    comm -23 "$work/appkit" "$work/partial" > "$work/missing"
    printf '%s: %s imports also exported by staged AppKit; %s absent from partial/reexport closure\n' \
        "$app" "$(wc -l < "$work/appkit")" "$(wc -l < "$work/missing")"
    cat "$work/missing"
done
printf '%s\n' 'Name overlap is not binding attribution; selectors, weak/dynamic lookup and behavior are excluded.'
