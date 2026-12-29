#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Exercise the platform-independent window and responder logic with fake SLS.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
headers=$stage/System/Library/PrivateFrameworks/SkyLight.framework/Headers
out=${APPKIT_HOST_TEST_OUT:-$root/build/host-tests}
cc=${HOST_CC:-cc}
mkdir -p "$out"
flags=(-std=c11 -Wall -Wextra -Werror)
"$cc" "${flags[@]}" "$root/tests/window_backend.c" \
    "$root/src/window/window_backend.c" -lm -o "$out/window-backend"
"$cc" "${flags[@]}" -I"$headers" "$root/tests/skylight_backend.c" \
    "$root/src/window/skylight_backend.c" "$root/src/window/window_backend.c" \
    -lm -o "$out/skylight-backend"
"$cc" "${flags[@]}" "$root/tests/responder_transition.c" \
    "$root/src/window/responder_transition.c" -o "$out/responder-transition"
"$cc" "${flags[@]}" "$root/tests/key_dispatch.c" \
    "$root/src/window/key_dispatch.c" -o "$out/key-dispatch"
"$cc" "${flags[@]}" "$root/tests/event_router.c" \
    "$root/src/window/event_router.c" -o "$out/event-router"
"$cc" "${flags[@]}" "$root/tests/event_geometry.c" \
    "$root/src/window/event_geometry.c" -o "$out/event-geometry"
"$cc" "${flags[@]}" "$root/tests/view_coordinates.c" \
    "$root/src/window/view_coordinates.c" -lm -o "$out/view-coordinates"
"$cc" "${flags[@]}" "$root/tests/window_geometry.c" \
    "$root/src/window/window_geometry.c" -lm -o "$out/window-geometry"
"$cc" "${flags[@]}" "$root/tests/window_transport.c" \
    "$root/src/window/window_transport.c" -o "$out/window-transport"
"$cc" "${flags[@]}" -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    "$root/tests/ws_window_backend.c" "$root/src/window/ws_window_backend.c" \
    "$root/src/window/window_backend.c" -lm -o "$out/ws-window-backend"
"$cc" "${flags[@]}" -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    "$root/tests/ws_transport.c" "$root/src/window/ws_transport.c" \
    "$root/src/window/window_transport.c" "$root/src/window/event_router.c" \
    "$root/src/window/key_dispatch.c" -o "$out/ws-transport"
"$cc" "${flags[@]}" -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    "$root/tests/bitmap_draw.c" "$root/src/window/bitmap_draw.c" -o "$out/bitmap-draw"
"$cc" "${flags[@]}" "$root/tests/view_draw.c" "$root/src/window/view_draw.c" -lm -o "$out/view-draw"
"$out/window-backend"
"$out/skylight-backend"
"$out/responder-transition"
"$out/key-dispatch"
"$out/event-router"
"$out/event-geometry"
"$out/view-coordinates"
"$out/window-geometry"
"$out/window-transport"
"$out/ws-window-backend"
"$out/ws-transport"
"$out/bitmap-draw"
"$out/view-draw"
