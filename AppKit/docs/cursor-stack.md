<!-- SPDX-License-Identifier: MIT -->
# NSCursor stack

The local cursor stack stores the previously active cursor on `push`, restores
it on `pop`, and treats an empty pop as a no-op. Both Tahoe's class `+pop` and
instance `-pop` selectors are implemented. Cursor stack and current-cursor
changes share one class monitor, so a push cannot publish its new cursor
between saving and replacing the prior value. Server shape requests use the
same monitor, preserving state-to-server request ordering across concurrent
set, push, and pop calls. The NSCursor ivar layout is unchanged.

`set`, `push`, and successful `pop` now publish the selected standard cursor
shape through the shared WindowServer connection. The shape mapping is
explicit: arrow 0, I-beam 1, crosshair 3, pointing hand 2, open hand 8, and
closed hand 9. Image-backed cursors fall back to the arrow until the client
protocol supports image upload. A missing server connection leaves local
cursor state intact.

Static evidence is Tahoe 26 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`).
`ipsw class-dump` confirms both `+pop` and `-pop`; the latter dispatches to the
class method at `0x7ff806ff73db`, while `+pop` is at `0x7ff806ff73f8` and
`push` at `0x7ff8070d2cb7`. Rizin inspected the exact extracted reference
artifact `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). Its
`push` appends the receiver under the AppKit lock and then sets the cursor;
`+pop` checks the stack before removing its last entry and updating the active
cursor. This supports the selector and empty-stack behavior; the local
implementation keeps previous-cursor restoration semantics. The pearOS
WindowServer client exposes `ws_cursor_set_shape`; its source defines the
standard shape IDs used by this mapping. That local service API is not a
Tahoe AppKit ABI claim. `ipsw class-dump` locates Tahoe `-[NSCursor set]` at
`0x7ff806f482d8`; Rizin shows its lock-protected active-cursor update and
handoff to cursor update logic. This validates the reference method identity
and flow, not this WindowServer adapter.

The fixture covers local class and instance pop, nested pushes, and
underflow. The fixture does not verify live WindowServer rendering, and custom
image and hotspot transfer remains TODO.
