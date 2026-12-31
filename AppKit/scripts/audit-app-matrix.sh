#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Static application compatibility matrix for staged pearOS AppKit clients.
set -euo pipefail
export LC_ALL=C

: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
target=${1:-$root/build/responder/AppKit.framework/Versions/C/AppKit}
out=${APPKIT_APP_MATRIX_OUT:-}
if [[ -n ${2:-} ]]; then
    echo "usage: $0 [appkit-target-binary]" >&2
    exit 2
fi
if [[ -z $out ]]; then
    echo "set APPKIT_APP_MATRIX_OUT to a new output directory" >&2
    exit 2
fi
if [[ -e $out ]]; then
    echo "output path already exists: $out" >&2
    exit 1
fi
reference=$stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit
test -f "$target" || { echo "repository AppKit not found: $target" >&2; exit 1; }
test -f "$reference" || { echo "staged AppKit not found: $reference" >&2; exit 1; }
command -v llvm-nm >/dev/null || { echo "llvm-nm is required" >&2; exit 1; }
command -v llvm-objdump >/dev/null || { echo "llvm-objdump is required" >&2; exit 1; }

mkdir -p "$out"
out=$(cd "$out" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/pears-app-matrix.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

hash_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    else
        shasum -a 256 "$1" | awk '{print $1}'
    fi
}

export_trie() {
    llvm-objdump --macho --exports-trie "$1" 2>/dev/null | awk '
        /^Exports trie:$/ { in_trie = 1; next }
        in_trie && /^0x[[:xdigit:]]+[[:space:]]+/ {
            sub(/^0x[[:xdigit:]]+[[:space:]]+/, "")
            print
        }
    ' | LC_ALL=C sort -u
}

export_trie "$reference" > "$work/reference"
export_trie "$target" > "$work/partial-direct"
cp "$work/partial-direct" "$work/partial"
partial_root=$(cd "$(dirname "$target")/../../.." && pwd)
llvm-objdump --macho --private-headers "$target" | awk '
    /cmd LC_REEXPORT_DYLIB/ { pending = 1; next }
    pending && /name / {
        sub(/^.*name /, "")
        sub(/ \(offset .*$/, "")
        print
        pending = 0
    }
' | LC_ALL=C sort -u > "$work/reexports"
while IFS= read -r install_name; do
    [[ -n $install_name ]] || continue
    dependency="$stage$install_name"
    if [[ ! -f $dependency ]]; then
        dependency="$partial_root/reexport-sysroot$install_name"
    fi
    if [[ ! -f $dependency && $install_name == */UIFoundation ]]; then
        dependency=${APPKIT_UIFOUNDATION_DYLIB:-}
    fi
    if [[ -f $dependency ]]; then
        export_trie "$dependency" >> "$work/partial"
    else
        printf 'note: unable to inspect target reexport %s\n' "$install_name" >&2
    fi
done < "$work/reexports"
LC_ALL=C sort -u "$work/partial" -o "$work/partial"
LC_ALL=C comm -23 "$work/partial" "$work/partial-direct" > "$work/partial-reexport"

printf 'role\tbinary\tsha256\n' > "$out/provenance.tsv"
printf 'reference-appkit\t%s\t%s\n' "$reference" "$(hash_file "$reference")" >> "$out/provenance.tsv"
printf 'target-appkit\t%s\t%s\n' "$target" "$(hash_file "$target")" >> "$out/provenance.tsv"

# Scan the role applications first, then every other staged Mach-O executable
# with AppKit-exported undefined imports. Stable ordering keeps reports
# comparable between builds.
: > "$work/candidates"
for role in \
    "Finder:$stage/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder" \
    "Dock:$stage/System/Library/CoreServices/Dock.app/Contents/MacOS/Dock" \
    "TextEdit:$stage/Applications/pearOS/textedit/TextEdit.app/Contents/MacOS/TextEdit" \
    "Terminal:$stage/Applications/Terminal.app/Contents/MacOS/Terminal" \
    "TopBar:$stage/usr/libexec/pearos/TopBar"; do
    name=${role%%:*}
    binary=${role#*:}
    if [[ -f $binary ]]; then
        printf '%s\t%s\n' "$name" "$binary" >> "$work/candidates"
    fi
done
while IFS= read -r binary; do
    [[ -f $binary && -x $binary ]] || continue
    name=${binary#"$stage"/}
    printf '%s\t%s\n' "$name" "$binary" >> "$work/candidates"
done < <(find "$stage/Applications/pearOS" "$stage/System/Library/CoreServices" \
    "$stage/usr/libexec/pearos" -type f -perm -u+x 2>/dev/null | LC_ALL=C sort)
LC_ALL=C sort -t $'\t' -k1,1 -u "$work/candidates" -o "$work/candidates"

printf 'app\tbinary\tsha256\tappkit_imports\tdirect\treexported\tmissing\n' > "$out/matrix.tsv"
printf 'app\tsymbol\tstatus\n' > "$out/symbols.tsv"
total_apps=0
total_imports=0
total_direct=0
total_reexport=0
total_missing=0
: > "$work/all-missing"

while IFS=$'\t' read -r app binary; do
    [[ -n $app ]] || continue
    if ! llvm-nm -u "$binary" 2>/dev/null | awk '{print $NF}' \
        | LC_ALL=C sort -u > "$work/imports"; then
        continue
    fi
    [[ -s $work/imports ]] || continue
    LC_ALL=C comm -12 "$work/reference" "$work/imports" > "$work/appkit"
    [[ -s $work/appkit ]] || continue
    LC_ALL=C comm -12 "$work/appkit" "$work/partial-direct" > "$work/direct"
    LC_ALL=C comm -12 "$work/appkit" "$work/partial-reexport" > "$work/reexported"
    LC_ALL=C comm -23 "$work/appkit" "$work/partial" > "$work/missing"
    a=$(wc -l < "$work/appkit" | tr -d ' ')
    d=$(wc -l < "$work/direct" | tr -d ' ')
    r=$(wc -l < "$work/reexported" | tr -d ' ')
    m=$(wc -l < "$work/missing" | tr -d ' ')
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$app" "$binary" "$(hash_file "$binary")" "$a" "$d" "$r" "$m" >> "$out/matrix.tsv"
    while IFS= read -r symbol; do
        [[ -n $symbol ]] && printf '%s\t%s\tdirect\n' "$app" "$symbol" >> "$out/symbols.tsv"
    done < "$work/direct"
    while IFS= read -r symbol; do
        [[ -n $symbol ]] && printf '%s\t%s\treexported\n' "$app" "$symbol" >> "$out/symbols.tsv"
    done < "$work/reexported"
    while IFS= read -r symbol; do
        if [[ -n $symbol ]]; then
            printf '%s\t%s\tmissing\n' "$app" "$symbol" >> "$out/symbols.tsv"
            printf '%s\t%s\n' "$app" "$symbol" >> "$work/all-missing"
        fi
    done < "$work/missing"
    total_apps=$((total_apps + 1))
    total_imports=$((total_imports + a))
    total_direct=$((total_direct + d))
    total_reexport=$((total_reexport + r))
    total_missing=$((total_missing + m))
done < "$work/candidates"

{
    printf 'AppKit application compatibility matrix (static)\n'
    printf 'reference AppKit: %s (%s)\n' "$reference" "$(hash_file "$reference")"
    printf 'target AppKit:    %s (%s)\n' "$target" "$(hash_file "$target")"
    printf 'apps with AppKit imports: %s\n' "$total_apps"
    printf 'appkit import overlaps: %s\n' "$total_imports"
    printf 'direct: %s\n' "$total_direct"
    printf 'via inspected reexports: %s\n' "$total_reexport"
    printf 'missing: %s\n' "$total_missing"
    printf 'distinct missing symbols: %s\n' "$(awk '{print $2}' "$work/all-missing" | LC_ALL=C sort -u | wc -l | tr -d ' ')"
    printf '\nMissing symbols by app count:\n'
    awk '{print $2}' "$work/all-missing" | LC_ALL=C sort | uniq -c | sort -rn
    printf '\nRole applications:\n'
    awk -F '\t' 'NR == 1 || $1 ~ /^(Finder|Dock|TextEdit|Terminal|TopBar)$/' "$out/matrix.tsv"
} > "$out/summary.txt"

cat > "$out/README.txt" <<'EOF'
Static app compatibility matrix.

matrix.tsv classifies every undefined AppKit symbol imported by each staged
Mach-O executable against the exact repository-built AppKit binary and its
inspected LC_REEXPORT_DYLIB closure. symbols.tsv holds one row per app/symbol.
provenance.tsv pins the staged reference AppKit and target binary by SHA-256.

This is a link-surface audit: it does not prove runtime binding, selector
behavior, leaked symbols, weak/dynamic lookup, or successful app launch.
EOF

printf 'Wrote application compatibility matrix to %s\n' "$out"
cat "$out/summary.txt"
