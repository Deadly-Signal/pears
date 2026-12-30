<!-- SPDX-License-Identifier: MIT -->
# NSToolbar overflow layout

`NSToolbar.visibleItems` now filters hidden items and computes a fitting set
when its internal available-width handoff has a finite value. It removes the
lowest-priority ordinary item first, breaking ties from the trailing edge,
keeps flexible-space entries in order, and exposes the clipped set and overflow
presence through private layout helpers. `NSToolbarItem` uses its existing
min/max size storage and adds Tahoe visibility priority and hidden state
without changing instance layout. Item widths use a custom view's frame when
available, then a stable label/image estimate bounded by min/max size.

The toolbar view has not yet been implemented, so the available-width handoff
is not connected to a live window layout. Without a supplied width, visible
items preserve the current complete-list behavior. The toolbar fixture covers
priority ordering, flexible spaces, visible/clipped sets, and overflow state;
it has not run in the current incomplete SDK stage.

## Tahoe evidence

Static evidence came from
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the matching extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `NSToolbarItem` min/max size, visibility-priority,
hidden, and visible APIs, plus `NSToolbar.visibleItems`. Rizin inspection
covered `NSToolbar.visibleItems` at `0x7ff806f2e5e2` and
`NSToolbarItem.visibilityPriority` at `0x7ff806ebecc2`. The method bodies
confirm that Tahoe's visible-item result is sourced through its toolbar view
and that visibility priority is held in item auxiliary state. These are
reference findings; this repository implementation remains unverified against
a built binary or guest runtime.
