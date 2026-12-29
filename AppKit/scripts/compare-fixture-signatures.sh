#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Compare a manually scoped first-window selector set via ipsw declarations.
set -euo pipefail
if [[ $# != 4 ]]; then
    echo "usage: $0 <Tahoe-cache> <Tahoe-AppKit-install-path> <pear-AppKit> <new-output-dir>" >&2
    exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
mkdir "$4"
out=$(cd "$4" && pwd)
filter='^(NSApplication|NSView|NSWindow)$'
ipsw --no-color class-dump "$1" "$2" --class "$filter" > "$out/tahoe.txt"
ipsw --no-color class-dump "$3" --class "$filter" > "$out/pear.txt"
ipsw --no-color class-dump "$1" "$2" --cat '.*' >> "$out/tahoe.txt"
ipsw --no-color class-dump "$3" --cat '.*' >> "$out/pear.txt"
cargo build --quiet --release --locked --manifest-path "$root/tools/appkit-abi/Cargo.toml" --bin signature-check
"$root/tools/appkit-abi/target/release/signature-check" \
    "$root/AppKit/first-window-selectors.json" "$out/tahoe.txt" "$out/pear.txt" > "$out/results.json"
echo "Wrote declaration comparison to $out/results.json"
