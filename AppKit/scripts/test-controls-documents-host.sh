#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Host-test portable controls/documents kernels: drag state and pasteboard storage.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
out=${APPKIT_CONTROLS_DOCS_TEST_OUT:-$root/build/host-tests}
cc=${HOST_CC:-cc}
flags=(-std=c11 -O2 -Wall -Wextra -Werror)
mkdir -p "$out"
"$cc" "${flags[@]}" "$root/tests/drag_state.c" "$root/src/drag_state.c" \
    -o "$out/drag-state"
"$out/drag-state"
"$cc" "${flags[@]}" -pthread "$root/tests/nspasteboard_service.c" \
    "$root/src/NSPasteboardService.c" -o "$out/nspasteboard-service"
"$out/nspasteboard-service"
if [[ -f $root/tests/file_promise_transport.c && \
      -f $root/src/NSFilePromiseTransport.c ]]; then
    "$cc" "${flags[@]}" -pthread "$root/tests/file_promise_transport.c" \
        "$root/src/NSFilePromiseTransport.c" -o "$out/file-promise-transport"
    "$out/file-promise-transport"
fi
