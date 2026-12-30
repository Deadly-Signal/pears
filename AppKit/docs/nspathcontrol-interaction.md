<!-- SPDX-License-Identifier: MIT -->
# NSPathControl interaction slice

`NSPathControl` now keeps a tracking rectangle synchronized with its bounds,
removes it before replacement or teardown, and refreshes it when the view moves
to a window. Mouse enter/exit continues to update the hovered component. Drag
destination callbacks validate the pasteboard against `allowedTypes` (or file
URL defaults), restrict accepted operations to copy, and update the highlighted
component as the drag moves. Local drags advertise copy and link; nonlocal
drags advertise copy.

`NSPathControlItem.image` is now typed as `NSImage` and drawn in a bounded
16-point component slot before the title. The component width estimate includes
that slot, while the image keeps its aspect ratio and the remaining label stays
centered. The focused fixture assigns a non-square image probe, draws into a
bitmap context, and checks that the image draw call receives bounded geometry.

Static reference evidence is from
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and the
matching extracted Tahoe binary `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `draggingEntered:`, `draggingUpdated:`,
`draggingExited:`, `draggingSourceOperationMaskForLocal:`, and
`updateTrackingAreas`. Rizin inspection of the exact extracted binary covered
`draggingEntered:` at `0x7ff807d3f2e8`, `draggingUpdated:` at
`0x7ff807d3f37d`, and `mouseEntered:` at `0x7ff807d3ba1d`.
Tahoe also exposes `clickedPathComponentCell` and `clickedPathItem`;
`clickedPathItem` is at `0x7ff807d3bded`. Rizin shows it obtaining the current
component cell and deriving that cell's path item. `pathComponentCells` is at
`0x7ff807d3be51` and reads the same auxiliary state. The local keyboard route
is an added interaction slice: Tahoe's `NSPathControl` class does not override
`keyDown:` in this dump, so no arrow/Return behavior parity is claimed.

`ipsw class-dump` reports `NSPathControlItem.image` as `NSImage *` and
`NSPathComponentCell.drawWithFrame:inView:` at `0x7ff807d41388`. `ipsw dyld
a2s` maps that exact address to the same selector in AppKit; Rizin shows the
component-cell path reading its image and computing image/title geometry before
delegating the draw operations. The repository uses a local aspect-fit 16-point
slot and does not claim Tahoe visual parity.

Keyboard focus selects the leaf path item by default. Left/Right moves a
separate selected-item reference through the current `pathItems`; Return or
Space activates it, and Down opens its menu in popup style at that component.
Selected and hovered states are drawn independently, and replacing `pathItems`
clears a selection whose object is no longer present. The selected item and
clicked component cell are stored in the existing auxiliary object, so neither
`NSPathControl` nor `NSPathControlItem` gains an ivar.

The local NSView tracking manager remains responsible for owner callbacks and
provides a fallback for fractional geometry or an unavailable server request.
For integral window-local geometry, NSPathControl now registers the same tag
with the shared WindowServer connection. The private backend sends AddTrackingArea
(30157) and RemoveTrackingArea (30160), so server enter/exit events reach the
existing NSView tag dispatcher. It converts the view's rectangle into window
coordinates and flips the vertical origin to the server's top-left convention.
The window identifier bridge and tracking tags are stored out of line, so this
adds no Tahoe-visible ivars.

Wire-shape evidence is from the pearOS WindowServer client/server workspace,
not Apple's implementation: `third_party/pearOS-SkyLight/server/sls_window.c`
handles 30157 with the window id, repeated region length, 64-bit tag, and inline
region at offsets `0x34`, `0x38`, `0x3c`, and `0x50`; it handles 30160 with the
window id and 64-bit tag at `0x20` and `0x24`. The matching
`third_party/pearOS-WindowServer/test/test_props.c` cases exercise both request
shapes, and `third_party/pearOS-WindowServer/include/ws.h` documents tracking
event IDs.
Tahoe API evidence remains the exact cache and extracted AppKit hashes above;
`ipsw class-dump` identifies `-[NSPathControl updateTrackingAreas]` at
`0x7ff807d3b07b`, and Rizin inspected that exact extracted-image address. The
cross-build fixture has not been run against a live WindowServer or guest.
