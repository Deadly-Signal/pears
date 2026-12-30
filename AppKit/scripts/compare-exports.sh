#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare the declared dyld export namespace including LC_REEXPORT_DYLIB closure.
set -euo pipefail

if [[ $# != 5 ]]; then
    echo "usage: $0 <cache-main> <reference-AppKit> <pear-AppKit> <pear-stage-root> <new-output-dir>" >&2
    exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cache=$(realpath "$1")
reference=$(realpath "$2")
target=$(realpath "$3")
stage=$(realpath "$4")
out=$5
extractor=${DSC_EXTRACT:-$root/tools/dsc-extract/build/dsc_extract}
objdump=${LLVM_OBJDUMP:-llvm-objdump}
install=/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit

# A fresh output directory prevents accidental overwrites of cached images.
mkdir "$out"
out=$(cd "$out" && pwd)
mkdir "$out/reference" "$out/target"
cargo build --quiet --locked --release --manifest-path "$root/tools/appkit-abi/Cargo.toml" --bin export-diff

if command -v sha256sum >/dev/null 2>&1; then
    hash_file() { sha256sum "$1" | awk '{print $1}'; }
elif command -v shasum >/dev/null 2>&1; then
    hash_file() { shasum -a 256 "$1" | awk '{print $1}'; }
else
    echo 'need sha256sum or shasum to record export provenance' >&2
    exit 1
fi

survey() {
    local side=$1 first=$2
    local -a pending=("$install") images=("$first")
    local -A seen=()
    local index=0 path image deps line dependency dump
    : > "$out/$side.manifest"
    printf 'side\tinstall_name\tartifact\tsha256\n' > "$out/$side.provenance.tsv"
    while (( index < ${#pending[@]} )); do
        path=${pending[index]}
        image=${images[index]}
        ((index += 1))
        [[ ${seen[$path]+yes} ]] && continue
        seen[$path]=1
        if [[ ! -f $image ]]; then
            if [[ $side == reference ]]; then
                image="$out/reference/image-$index"
                "$extractor" extract "$cache" "$path" "$image" >&2
            else
                echo "missing target reexport $path in $stage" >&2
                exit 1
            fi
        fi
        dump="$out/$side/exports-$index.txt"
        "$objdump" --macho --exports-trie "$image" > "$dump"
        printf '%s\t%s\n' "$path" "$dump" >> "$out/$side.manifest"
        printf '%s\t%s\t%s\t%s\n' "$side" "$path" "$image" \
            "$(hash_file "$image")" >> "$out/$side.provenance.tsv"
        deps=$("$objdump" --macho --dylibs-used "$image")
        while IFS= read -r line; do
            if [[ $line =~ ^[[:space:]]*(/[^[:space:]]+)[[:space:]]\(.*reexport\) ]]; then
                dependency=${BASH_REMATCH[1]}
                pending+=("$dependency")
                if [[ $side == target ]]; then
                    images+=("$stage$dependency")
                else
                    images+=("")
                fi
            elif [[ $line =~ ^[[:space:]]+[^[:space:]]+[[:space:]]+\(compatibility[[:space:]]version[[:space:]].*reexport ]]; then
                echo "unsupported reexport dependency in $path: $line" >&2
                exit 1
            fi
        done <<< "$deps"
    done
}

survey reference "$reference"
survey target "$target"
"$root/tools/appkit-abi/target/release/export-diff" "$out/reference.manifest" "$out/target.manifest" > "$out/comparison.json"
printf 'Wrote declared export comparison to %s/comparison.json\n' "$out"
