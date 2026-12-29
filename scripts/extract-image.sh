#!/bin/sh
# SPDX-License-Identifier: MIT
# Extract one image from a local dyld shared cache.
# Prefers ipsw (handles slide info and adds Objective-C symbols); falls back to
# the bundled dependency-free dsc_extract when ipsw is not installed.
set -eu

if [ "$#" -ne 3 ]; then
  echo "usage: $0 <cache-main> <install-path> <output>" >&2
  exit 2
fi

cache=$1
image=$2
output=$3
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
outdir=$(dirname -- "$output")

if command -v ipsw >/dev/null 2>&1; then
  mkdir -p "$outdir"
  ipsw dyld extract "$cache" "$image" --objc -o "$outdir"
elif [ -x "$root/tools/dsc-extract/build/dsc_extract" ]; then
  mkdir -p "$outdir"
  "$root/tools/dsc-extract/build/dsc_extract" extract "$cache" "$image" "$output"
else
  echo "neither ipsw nor tools/dsc-extract/build/dsc_extract is available" >&2
  exit 1
fi
