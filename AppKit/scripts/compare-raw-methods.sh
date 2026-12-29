#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare a selected Tahoe cache class inventory against a chained pearOS image.
set -euo pipefail
if [[ $# != 4 ]]; then
    echo "usage: $0 <Tahoe-cache> <extracted-Tahoe-AppKit> <pear-AppKit> <new-output-dir>" >&2
    exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
mkdir "$4"
out=$(cd "$4" && pwd)
"$root/AppKit/scripts/inventory-first-window.sh" "$1" "$2" "$out/tahoe"
cargo build --quiet --release --locked --manifest-path "$root/tools/appkit-abi/Cargo.toml" --bin raw-methods --bin compare-raw
"$root/tools/appkit-abi/target/release/raw-methods" "$3" > "$out/pear-raw.json"
"$root/tools/appkit-abi/target/release/compare-raw" "$root/AppKit/first-window-raw-selectors.json" \
    "$out/tahoe/first-window-abi.json" "$out/pear-raw.json" > "$out/comparison.json"
printf 'Wrote raw encoding comparison to %s/comparison.json\n' "$out"
