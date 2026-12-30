#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare Objective-C method-name strings in staged desktop apps and AppKit.
set -euo pipefail
export LC_ALL=C

: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
if [[ $# -gt 1 ]]; then
    printf 'usage: %s [exact-staged-appkit-binary]\n' "$0" >&2
    exit 2
fi

stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
appkit=${1:-$stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit}
objdump=${LLVM_OBJDUMP:-llvm-objdump}
strings=${STRINGS:-strings}
work=$(mktemp -d "${TMPDIR:-/tmp}/pears-appkit-selectors.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

if [[ ! -f "$appkit" ]]; then
    printf 'missing exact staged AppKit target: %s\n' "$appkit" >&2
    exit 1
fi

# Decode only __objc_methname (not arbitrary cstrings). Objective-C selector
# references point at these NUL-delimited names; set membership is a candidate
# signal, not proof that a selector is messaged or resolved to AppKit.
method_names() {
    local binary=$1 output=$2 hexfile=$3
    "$objdump" --macho --section=__objc_methname --full-contents "$binary" |
        awk '
            /^[[:space:]]*[[:xdigit:]]+[[:space:]]/ {
                for (i = 2; i <= NF; i++) {
                    if (i > 5 || length($i) > 8 || length($i) % 2 ||
                        $i !~ /^[[:xdigit:]]+$/) break
                    printf "%s", $i
                }
            }
        ' > "$hexfile"
    xxd -r -p "$hexfile" | "$strings" -a -n 1 |
        awk '/^[A-Za-z_.$][A-Za-z0-9_.$:]*$/ { print }' |
        LC_ALL=C sort -u > "$output"
}

method_names "$appkit" "$work/appkit" "$work/appkit.hex"
hash_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        printf 'need sha256sum or shasum to record exact-input provenance\n' >&2
        exit 1
    fi
}
printf '# exact-appkit\t%s\t%s\n' "$appkit" "$(hash_file "$appkit")" >&2
printf 'app\tselector\tclassification\n'
for app in Dock Finder; do
    binary="$stage/System/Library/CoreServices/$app.app/Contents/MacOS/$app"
    if [[ ! -f "$binary" ]]; then
        printf 'missing staged desktop executable: %s\n' "$binary" >&2
        exit 1
    fi
    printf '# exact-%s\t%s\t%s\n' "$app" "$binary" "$(hash_file "$binary")" >&2
    method_names "$binary" "$work/$app" "$work/$app.hex"
    while IFS= read -r selector; do
        [[ -n "$selector" ]] || continue
        printf '%s\t%s\tname-present-in-both-objc-methname-sections\n' "$app" "$selector"
    done < <(comm -12 "$work/appkit" "$work/$app")
done
printf '%s\n' \
    '# Static candidate audit only: shared method-name strings do not establish selref use, a call site, receiver class, framework binding, or runtime behavior.' \
    '# App selectors may resolve to another image, a superclass/category, a proxy, or dynamic lookup; absence can reflect indirect/dynamic use or stripped metadata.'
