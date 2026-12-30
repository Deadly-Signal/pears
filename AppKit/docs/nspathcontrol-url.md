<!-- SPDX-License-Identifier: MIT -->
# NSPathControl URL model

`NSPathControl.URL` now creates an ordered root-to-leaf `pathItems` chain for
URLs whose Foundation implementation exposes path components. Assigning
`pathItems` copies the array and makes the last item's URL the control URL;
an empty list clears it. Each generated `NSPathControlItem` stores the
component URL and a display title. Standard, navigation-bar, and pop-up styles
draw bounded component labels and separators, with the placeholder shown for
an empty path. Pointer presses record `clickedPathItem` and send the inherited
action; a second click sends `doubleAction`. This keeps the existing four-ivar
`NSPathControl` tail unchanged.

Reference declarations were read from Tahoe 26 build 25G229 x86-64h with
ipsw 3.1.764 at `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). The
class record confirms the four tail offsets and the URL/pathItems selectors.
Rizin used the exact extracted `temp/extracted/AppKit` image (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`). At the
`ipsw` address
for `setURL:` (`0x7ff807d3c145`), its body forwards through the auxiliary URL
value path. `setPathItems:` (`0x7ff807d3bfa1`) follows the same auxiliary
storage path. `drawRect:` (`0x7ff807d3ab27`) calls the superclass, obtains its
path cell, and draws that cell in the control bounds. `_mouseDown:`
(`0x7ff807d3d373`) converts the event point, asks the cell for the clicked
component, and routes action through cell/delegate behavior. The local
implementation uses the public path item model and its own width/hit-test
calculation; it does not claim compatibility with Tahoe's private cell
tracking, pop-up menu, drag/drop, or delegate callback details. Tahoe's
`NSEvent -clickCount` at `0x7ff806fa2838` reads the mouse click-count field at
`self+0x34`; the local getter keeps that selector available without adding
instance storage.

The focused fixture checks URL-to-components and components-to-URL round
trips, style normalization, component hit selection, single/double action
routing, disabled state, and allowed types. It compiles with warnings as
errors. Hover/tracking-area updates, real mouse-up tracking, drag/drop,
allowed-type enforcement, and the Tahoe pop-up menu/delegate path remain TODOs.
