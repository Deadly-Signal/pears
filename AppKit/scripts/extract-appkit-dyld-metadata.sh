#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Collect static dyld-cache and extracted-AppKit metadata for local auditing.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cache=${1:-"$root/temp/dyld-local/dyld_shared_cache_x86_64h"}
image=${2:-"$root/temp/extracted/AppKit"}
out=${3:-"$root/temp/appkit-dyld-metadata"}

for input in "$cache" "$image"; do
    if [[ ! -f "$input" ]]; then
        printf 'error: input file does not exist: %s\n' "$input" >&2
        exit 2
    fi
done
for tool in ipsw llvm-readobj llvm-nm sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf 'error: required tool not found in PATH: %s\n' "$tool" >&2
        exit 2
    fi
done

mkdir -p "$out"
cache=$(realpath "$cache")
image=$(realpath "$image")
out=$(realpath "$out")

{
    printf 'cache: %s\n' "$cache"
    printf 'cache_bytes: %s\n' "$(wc -c < "$cache" | tr -d '[:space:]')"
    printf 'image: %s\n' "$image"
    printf 'image_bytes: %s\n' "$(wc -c < "$image" | tr -d '[:space:]')"
} > "$out/inputs.txt"
{
    ipsw version
    llvm-readobj --version | head -n 1
    llvm-nm --version | head -n 1
} > "$out/tool-versions.txt"
sha256sum "$cache" "$image" > "$out/SHA256SUMS"
ipsw dyld info "$cache" > "$out/cache-info.txt"
ipsw dyld image "$cache" AppKit > "$out/appkit-cache-image.txt"
llvm-readobj --file-headers --sections "$image" > "$out/appkit-macho-sections.txt"
llvm-nm --extern-only --defined-only "$image" \
    > "$out/appkit-exported-symbols.txt"
llvm-nm --extern-only --undefined-only "$image" \
    > "$out/appkit-global-undefined-symbols.txt"

printf 'Wrote dyld/AppKit metadata to %s\n' "$out"
printf 'Files: inputs.txt tool-versions.txt SHA256SUMS cache-info.txt\n'
printf '       appkit-cache-image.txt\n'
printf '       appkit-macho-sections.txt appkit-exported-symbols.txt\n'
printf '       appkit-global-undefined-symbols.txt\n'
