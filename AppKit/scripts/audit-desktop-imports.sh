#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare direct desktop imports against the staged and repository AppKit.
set -euo pipefail
export LC_ALL=C
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
partial=${1:-$root/build/responder/AppKit.framework/Versions/C/AppKit}
report=${APPKIT_DESKTOP_IMPORT_REPORT:-}
if [[ $# -gt 1 ]]; then
    printf 'usage: %s [partial-appkit-binary]\n' "$0" >&2
    exit 2
fi
reference=$stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit
nm=${LLVM_NM:-llvm-nm}
objdump=${LLVM_OBJDUMP:-llvm-objdump}
work=$(mktemp -d "${TMPDIR:-/tmp}/pears-appkit-imports.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

test -f "$partial" && test -f "$reference"

# Use dyld's export trie rather than the Mach-O symbol table. The latter can
# contain global symbols that are not part of the library's exported namespace.
export_trie_symbols() {
    "$objdump" --macho --exports-trie "$1" | awk '
        /^Exports trie:$/ { in_trie = 1; next }
        in_trie && /^0x[[:xdigit:]]+[[:space:]]+/ {
            sub(/^0x[[:xdigit:]]+[[:space:]]+/, "")
            print
        }
    ' | LC_ALL=C sort -u
}

export_trie_symbols "$reference" > "$work/reference"
export_trie_symbols "$partial" > "$work/partial-direct"
cp "$work/partial-direct" "$work/partial"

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
        export_trie_symbols "$dependency" >> "$work/partial"
    else
        printf 'note: unable to inspect partial reexport %s\n' "$install_name" >&2
    fi
done < "$work/reexports"
LC_ALL=C sort -u "$work/partial" -o "$work/partial"
comm -23 "$work/partial" "$work/partial-direct" > "$work/partial-reexport"

if [[ -n "$report" ]]; then
    mkdir -p "$(dirname "$report")"
    printf 'app\tsymbol\tstatus\n' > "$report"
    provenance="$report.provenance.tsv"
    printf 'role\tbinary\tsha256\n' > "$provenance"
    if command -v sha256sum >/dev/null 2>&1; then
        hash_file() { sha256sum "$1" | awk '{print $1}'; }
    elif command -v shasum >/dev/null 2>&1; then
        hash_file() { shasum -a 256 "$1" | awk '{print $1}'; }
    else
        echo 'need sha256sum or shasum to write artifact provenance' >&2
        exit 1
    fi
    printf 'reference-appkit\t%s\t%s\n' "$reference" "$(hash_file "$reference")" >> "$provenance"
    printf 'target-appkit\t%s\t%s\n' "$partial" "$(hash_file "$partial")" >> "$provenance"
fi

for app in Dock Finder; do
    binary="$stage/System/Library/CoreServices/$app.app/Contents/MacOS/$app"
    test -f "$binary"
    "$nm" -u "$binary" | awk '{print $NF}' | LC_ALL=C sort -u > "$work/imports"
    comm -12 "$work/reference" "$work/imports" > "$work/appkit"
    comm -23 "$work/appkit" "$work/partial" > "$work/missing"
    comm -12 "$work/appkit" "$work/partial-direct" > "$work/direct"
    comm -12 "$work/appkit" "$work/partial-reexport" > "$work/reexported"
    printf '%s: %s imports also exported by staged AppKit; %s direct, %s via reexport, %s absent from partial/reexport closure\n' \
        "$app" "$(wc -l < "$work/appkit")" "$(wc -l < "$work/direct")" \
        "$(wc -l < "$work/reexported")" "$(wc -l < "$work/missing")"
    cat "$work/missing"
    if [[ -n "$report" ]]; then
        while IFS= read -r symbol; do
            printf '%s\t%s\tdirect\n' "$app" "$symbol" >> "$report"
        done < "$work/direct"
        while IFS= read -r symbol; do
            printf '%s\t%s\treexported\n' "$app" "$symbol" >> "$report"
        done < "$work/reexported"
        while IFS= read -r symbol; do
            printf '%s\t%s\tmissing\n' "$app" "$symbol" >> "$report"
        done < "$work/missing"
    fi
done
if [[ -n "$report" ]]; then
    printf 'wrote import classification TSV: %s\n' "$report"
    printf 'wrote exact-binary SHA-256 provenance: %s.provenance.tsv\n' "$report"
fi
printf '%s\n' 'Import candidates are matched against export-trie names; this is not binding attribution. Selectors, weak/dynamic lookup and behavior are excluded.'
