#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Generate a local first-window metadata inventory; never commit the output.
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "usage: $0 <cache-main> <extracted-appkit> <output-directory>" >&2
    exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cache=$1
image=$2
out=$3
mkdir -p "$out"

cargo build --quiet --locked --release --manifest-path "$root/tools/objc-list-rs/Cargo.toml"
cargo build --quiet --locked --release --manifest-path "$root/tools/appkit-abi/Cargo.toml"
"$root/tools/objc-list-rs/target/release/objc-list" "$cache" --image "$image" \
    > "$out/appkit-schema9.jsonl"
"$root/tools/appkit-abi/target/release/appkit-abi" "$out/appkit-schema9.jsonl" \
    > "$out/first-window-abi.json"
printf 'Wrote first-window metadata to %s\n' "$out/first-window-abi.json"
