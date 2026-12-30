<!-- SPDX-License-Identifier: MIT -->
# NSMenu window tracking

`popUpMenuPositioningItem:atLocation:inView:` creates a borderless window and
lays out visible rows in a flipped content view. Mouse movement and dragging
update the highlighted enabled item; releasing on an item invokes its action.
Separators and disabled items cannot activate. Cancellation and activation
close the popup and restore the key window that was active before it opened.
The row view revalidates its snapshot against current menu membership on every
pointer update, so removing an item while a popup is open clears its highlight
and prevents a stale row from dispatching an action.
When a positioning item is supplied, its row center is placed at the converted
screen location; without an item, the menu opens upward from that location.
Screen-edge clamping can shift either placement to keep the popup visible.
Hovering an enabled item with a submenu for 300 ms opens a second popup at the
row edge. Changing rows, leaving the tracking view, cancelling the parent menu,
or activating an action invalidates the pending timer. The timer uses common
run-loop modes and weakly references the menu and item, so it cannot keep a
closed menu hierarchy alive.

The menu view registers an `NSView` tracking rectangle for enter/exit updates.
Pointer events outside the menu window are still open. Text width uses a
bounded character estimate because measured glyph layout is not yet exposed to
this menu surface.

## Tahoe evidence

Static evidence came from `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and the
matching extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `popUpMenuPositioningItem:atLocation:inView:`,
`cancelTracking`, `highlightItem:`, and the submenu APIs. Rizin inspected
`popUpMenuPositioningItem:atLocation:inView:` at `0x7ff8070f450c` and
`cancelTracking` at `0x7ff806fef48b`; both are short forwarding stubs into
another implementation and do not expose the row-placement algorithm. The
selected-row anchoring described above is repository behavior, not a claim
that static inspection proved Tahoe's exact placement. No guest presentation
result is claimed.
