# NSWindow screen and title surface

`NSWindow` now accepts the undecorated and titled style-mask values used by
the first-window fixture, preserves the copied `title` and reports its exact
`styleMask`. `screen` chooses the screen with the greatest frame intersection
and falls back to nearest screen center; `deepestScreen` returns the screen
with the greatest intersection or `nil` when the window is off all screens.
Frame/content rectangle conversion is identity for the
accepted styles because the current provider draws no titlebar or border.
Other style masks return an empty rectangle and are rejected at initialization.

Inspection of `temp/dyld-local/dyld_shared_cache_x86_64h` with ipsw 3.1.764
located Tahoe 25G229's class methods
`frameRectForContentRect:styleMask:` at `0x7ff806ddd0c2` and
`contentRectForFrameRect:styleMask:` at `0x7ff806ddda61`, `screen` at
`0x7ff806eccde5`, and `deepestScreen` at `0x7ff806ee4a21`. Rizin disassembly of
the extracted Tahoe AppKit artifact shows both methods dispatch to an internal
class implementation with the CGRect passed on the stack and the style mask in
`rcx`; `deepestScreen` iterates all screens and chooses the greatest nonempty
intersection. That validates the selector ABI and algorithm, not the
unsupported style-specific metrics. The client API in the open pearOS WindowServer headers
has no window-title or decoration setter, so title chrome remains unimplemented.

`AppKit/tests/first-window.m` checks title round-trip, the accepted style mask,
identity conversion for that undecorated rendering path, and screen lookup.
The fixture is cross-compiled and linked by the responder build; it has not
been guest-run.
