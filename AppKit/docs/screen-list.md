<!-- SPDX-License-Identifier: MIT -->
# NSScreen list and display geometry

`NSScreen.screens` returns a snapshot array of the displays the current
WindowServer connection can enumerate. Screen objects are cached out of line by
screen number, so repeated snapshots preserve object identity without changing
Tahoe's opaque `_state` layout. `mainScreen` is the first enumerated screen;
each object's `frame` is read from the live provider instead of being frozen
when the object is created. With no connected display, `screens` is empty and
`mainScreen` is nil.

The current pearOS client exposes only `ws_conn_screen`, which returns the
primary display width and height. It has no display-count or per-display
origin API, so this adapter currently enumerates screen zero at origin `(0,0)`.
The abstraction accepts a screen number for geometry reads, but returns no
geometry for indices the server does not expose. Adding true multi-display
enumeration requires a WindowServer client API that supplies stable display
identities, frames, and origins; inventing additional displays from the single
primary size would produce invalid screen coordinates. `visibleFrame` still
matches `frame` because the local server has no work-area reservation data.

Static Tahoe evidence uses the macOS 26.7 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
extracted AppKit `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` reports the `screens`, `mainScreen`, and `frame` APIs;
Rizin at `+[NSScreen screens]` (`0x7ff8072e1970`) follows the Swift-backed
screen collection accessor, `mainScreen` (`0x7ff8072e19f0`) forwards through
the primary-screen accessor, and `-[NSScreen frame]` (`0x7ff8072e0000`) reads
the screen state frame. The local `screen` fixture covers the available
single-display list, stable object identity, frame, color space, and metadata;
it does not claim multi-display runtime parity.
