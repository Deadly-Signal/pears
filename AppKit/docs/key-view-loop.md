<!-- SPDX-License-Identifier: MIT -->
# NSView key-view links

`NSView.nextKeyView` and `previousKeyView` now use weak out-of-line maps, so
the Tahoe instance layout stays unchanged. Setting a next view updates the
reverse link, detaches any displaced pair, and rejects self-links. `NSWindow`
can advance or reverse from the current first responder, skipping detached,
hidden, and non-focusable views while detecting broken cycles. Automatic loop
construction and Tab/Shift-Tab event routing remain open.

The exact Tahoe evidence source is
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`); the
disassembly input is `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms the `NSView` next/previous selectors and the three
`NSWindow` selection methods. Rizin inspected `-[NSView setNextKeyView:]` at
`0x7ff806dda1f3` and `-[NSView nextKeyView]` at `0x7ff806dda298`; the latter
reads Tahoe's out-of-line next-view map. It also inspected
`-[NSWindow selectKeyViewFollowingView:]` at `0x7ff80710b9d6`,
`selectNextKeyView:` at `0x7ff807c6e378`, and
`selectPreviousKeyView:` at `0x7ff807c6e555`. These are static API and code
shape references; the local fixture has not been built or guest-run.
