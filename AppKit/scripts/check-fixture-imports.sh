#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Inspect only AppKit's explicit reexports and the fixture's AppKit imports.
set -euo pipefail
if [[ $# != 5 ]]; then
    echo "usage: $0 <Tahoe-AppKit> <Tahoe-CoreText> <pear-AppKit> <pear-fixture> <new-output-dir>" >&2
    exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
objdump=${LLVM_OBJDUMP:-llvm-objdump}
mkdir "$5"
out=$(cd "$5" && pwd)
cargo build --quiet --locked --release --manifest-path "$root/tools/appkit-abi/Cargo.toml" --bin export-diff --bin fixture-check
"$objdump" --macho --dylibs-used "$1" > "$out/reference-dylibs.txt"
"$objdump" --macho --dylibs-used "$2" > "$out/coretext-dylibs.txt"
"$objdump" --macho --dylibs-used "$4" > "$out/fixture-dylibs.txt"
grep -Fq '/System/Library/Frameworks/CoreText.framework/Versions/A/CoreText ' "$out/reference-dylibs.txt"
grep -Fq '/System/Library/Frameworks/CoreText.framework/Versions/A/CoreText ' "$out/coretext-dylibs.txt"
grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit ' "$out/fixture-dylibs.txt"
"$objdump" --macho --exports-trie "$1" > "$out/reference.txt"
"$objdump" --macho --exports-trie "$2" > "$out/coretext.txt"
"$objdump" --macho --exports-trie "$3" > "$out/pear.txt"
"$objdump" --macho --chained-fixups "$4" > "$out/fixups.txt"
printf 'AppKit\t%s\n' "$out/reference.txt" > "$out/reference.manifest"
printf 'CoreText\t%s\n' "$out/coretext.txt" > "$out/coretext.manifest"
printf 'pear-AppKit\t%s\n' "$out/pear.txt" > "$out/pear.manifest"
"$root/tools/appkit-abi/target/release/export-diff" "$out/reference.manifest" "$out/pear.manifest" > "$out/pear.json"
"$root/tools/appkit-abi/target/release/export-diff" "$out/reference.manifest" "$out/coretext.manifest" > "$out/coretext.json"
"$root/tools/appkit-abi/target/release/fixture-check" "$out/pear.json" "$out/coretext.json" "$out/fixups.txt" > "$out/result.json"
echo "Wrote static fixture and explicit-reexport comparison to $out/result.json"
