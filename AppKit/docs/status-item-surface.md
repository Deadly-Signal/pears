<!-- SPDX-License-Identifier: MIT -->
# Status-item surface

`NSStatusBar.systemStatusBar` now owns status items and a single top-edge
borderless window. Each item owns an `NSStatusBarButton`; the button's action
route returns to `NSStatusItem.performClick:` so item menus and user target
actions share one dispatch path. Visible items relayout from right to left
when length, title, visibility, or membership changes. Each layout reads the
current main-screen frame, moves/resizes the bar window to the display's top
edge, resizes its content view, and clamps successive item widths to the
available horizontal extent. The current surface uses one horizontal bar and
a 24 point height; display topology and native WindowServer menu-bar ownership
remain open. Screen bounds are read again on each relayout, so the next item
change applies updated display dimensions without retaining a launch-time size.

## Tahoe static evidence

Evidence came from `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the matching extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms the `NSStatusBar` class and
`NSStatusBarButton : NSButton` relationship, including
`systemStatusBar`, `statusItemWithLength:`, `removeStatusItem:`, and
`initWithFrame:inStatusBar:`. Rizin inspected the system-bar singleton at
`0x7ff80702c414`, item creation at `0x7ff80702c60e`, status-control creation
at `0x7ff80702e44d`, and button initialization at `0x7ff80702e57f`. The
`isVertical` implementation at `0x7ff80702f50c` returns zero, matching the
horizontal orientation used by this first status-bar surface.

The focused status-item fixture exercises the native button's action route,
checks the created bar window against the current screen frame, and verifies
that item length changes update button geometry. Its Objective-C build is
pending the complete PureDarwin SDK; no runtime parity claim is made.
