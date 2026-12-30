#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
build=$(mktemp -d "${TMPDIR:-/tmp}/pearos-icc-profile.XXXXXXXX")
trap 'rm -rf "$build"' EXIT
cc=${APPKIT_HOST_CC:-cc}
"$cc" -std=c11 -O2 -Wall -Wextra -Werror \
    "$root/AppKit/tests/icc_profile_validation.c" \
    -o "$build/icc-profile-validation"
"$build/icc-profile-validation"
