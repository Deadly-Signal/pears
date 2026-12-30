<!-- SPDX-License-Identifier: MIT -->
# NSPathControl URL model

`NSPathControl.URL` now creates an ordered root-to-leaf `pathItems` chain for
URLs whose Foundation implementation exposes path components. Assigning
`pathItems` copies the array and makes the last item's URL the control URL;
an empty list clears it. Each generated `NSPathControlItem` stores the
component URL and a display title. This keeps the existing four-ivar
`NSPathControl` tail unchanged.

Reference declarations were read from Tahoe 26 build 25G229 x86-64h with
`ipsw class-dump` at `temp/dyld-local/dyld_shared_cache_x86_64h`. The class
record confirms the four tail offsets and the URL/pathItems selectors. Rizin
used the exact extracted `temp/extracted/AppKit` image. At the `ipsw` address
for `setURL:` (`0x7ff807d3c145`), its body forwards through the auxiliary URL
value path. `setPathItems:` (`0x7ff807d3bfa1`) follows the same auxiliary
storage path. The path hierarchy behavior is repository implementation; the
disassembly does not establish the full private helper behavior.

The focused fixture checks URL-to-components and components-to-URL round
trips, editable/style state, and allowed types. It compiles with warnings as
errors. Drawing, tracking, drag/drop, allowed-type enforcement, and
double-action dispatch remain TODOs.
