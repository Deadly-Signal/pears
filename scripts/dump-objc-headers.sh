#!/bin/sh
# SPDX-License-Identifier: MIT
# Dump Objective-C headers for one cache image with ipsw.
set -eu

if [ "$#" -ne 3 ]; then
  echo "usage: $0 <cache-main> <install-path> <output-dir>" >&2
  exit 2
fi

command -v ipsw >/dev/null 2>&1 || {
  echo "ipsw is required for header dumps" >&2
  exit 1
}

cache=$1
image=$2
outdir=$3
mkdir -p "$outdir"
ipsw --no-color -V class-dump "$cache" "$image" --headers --output "$outdir"
