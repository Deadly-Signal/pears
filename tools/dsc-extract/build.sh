#!/bin/sh
# SPDX-License-Identifier: MIT
# Build the dsc_extract dyld shared cache extractor (C++23).
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BUILD_DIR="$SCRIPT_DIR/build"
mkdir -p "$BUILD_DIR"

CXX=${CXX:-g++}
CXXFLAGS=${CXXFLAGS:-"-O2 -Wall -Wextra -Wpedantic"}

echo "building dsc_extract -> $BUILD_DIR/dsc_extract"
# shellcheck disable=SC2086
"$CXX" -std=c++23 $CXXFLAGS \
    "$SCRIPT_DIR/src/main.cpp" \
    "$SCRIPT_DIR/src/cache.cpp" \
    "$SCRIPT_DIR/src/slide.cpp" \
    "$SCRIPT_DIR/src/extract.cpp" \
    -o "$BUILD_DIR/dsc_extract"
echo "ok"
