#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
host_cc=${APPKIT_HOST_CC:-cc}
out=${APPKIT_MACHO_FIX_TEST_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/appkit-macho-loadcmd.XXXXXX")}
remove_out=0
if [[ -z ${APPKIT_MACHO_FIX_TEST_OUT:-} ]]; then
    remove_out=1
fi
cleanup() {
    if [[ $remove_out == 1 ]]; then rm -rf "$out"; fi
}
trap cleanup EXIT
mkdir -p "$out"

"$host_cc" -std=c11 -Wall -Wextra -Werror \
    "$root/tools/macho-loadcmd-fix.c" -o "$out/macho-loadcmd-fix"
"$host_cc" -std=c11 -Wall -Wextra -Werror \
    "$root/tests/macho-loadcmd-fixture.c" -o "$out/macho-loadcmd-fixture"

duplicate="$out/duplicate.dylib"
"$out/macho-loadcmd-fixture" create "$duplicate" duplicate
"$out/macho-loadcmd-fixture" check "$duplicate" 1 1 2
"$out/macho-loadcmd-fix" "$duplicate" \
    /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation
"$out/macho-loadcmd-fixture" check "$duplicate" 0 1 1
"$out/macho-loadcmd-fix" "$duplicate" \
    /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation

malformed="$out/malformed.dylib"
"$out/macho-loadcmd-fixture" create "$malformed" malformed
cp "$malformed" "$out/malformed.before"
if "$out/macho-loadcmd-fix" "$malformed" \
    /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation; then
    echo "malformed load command was accepted" >&2
    exit 1
fi
cmp "$out/malformed.before" "$malformed"

signed="$out/signed.dylib"
"$out/macho-loadcmd-fixture" create "$signed" signed
cp "$signed" "$out/signed.before"
if "$out/macho-loadcmd-fix" "$signed" \
    /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation; then
    echo "code-signed image was accepted" >&2
    exit 1
fi
cmp "$out/signed.before" "$signed"

printf 'PASS: duplicate removal, idempotence, malformed-input rejection, and signed-image rejection\n'
