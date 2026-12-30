<!-- SPDX-License-Identifier: MIT -->
# NSCursor stack

The local cursor stack stores the previously active cursor on `push`, restores
it on `pop`, and treats an empty pop as a no-op. Both Tahoe's class `+pop` and
instance `-pop` selectors are implemented. Cursor stack and current-cursor
changes share one class monitor, so a push cannot publish its new cursor
between saving and replacing the prior value. The NSCursor ivar layout is
unchanged.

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
implementation keeps previous-cursor restoration semantics.

The fixture covers class and instance pop, nested pushes, and underflow. The
local implementation still tracks cursor state only; WindowServer cursor image
and hotspot updates remain TODO.
