<!-- SPDX-License-Identifier: MIT -->
# Menu ABI and validation

The local `NSMenu` and `NSMenuItem` declarations now preserve Tahoe's
`__mFlags` and `__miFlags` bitfield encodings. Menu delegate and
`autoenablesItems` state lives in an associated holder, so the six-ivar
`NSMenu` extent remains unchanged. `NSMenu -update` calls
`menuNeedsUpdate:`, lets `menu:updateItem:atIndex:shouldCancel:` stop the
update walk, and applies target `validateMenuItem:` results when automatic
enabling is on. Delegate key-equivalent handling runs after local item
matching.

Reference evidence is macOS 26 build 25G229 x86-64h from
`temp/dyld-local/dyld_shared_cache_x86_64h`. The `ipsw class-dump` class
records and `NSMenuDelegate` protocol were captured in
`temp/menu-tahoe-ipsw.txt`, `temp/menuitem-tahoe-ipsw.txt`, and
`temp/nsmenudelegate-tahoe-ipsw.txt`; these files remain local. Tahoe's menu
flag fields and optional callback signatures were copied from those records.

Rizin was run on the extracted reference at the `ipsw --re` addresses listed
for `NSMenu -update` and `-performKeyEquivalent:`. It resolved those addresses
to different selector symbols, so this disassembly did not confirm either
method body and is not used as behavioral evidence. The declaration and
protocol evidence above is static only. The menu fixture cross-builds; live
menu presentation and guest behavior remain unverified.

The current cross-built framework at
`AppKit/build/menu-pass/AppKit.framework/Versions/C/AppKit` has SHA-256
`6a049f700e2f88bab65a86b8f26011fd592740c5714a81b4f8f788e1d0d3ef78`.
Against the same Tahoe inventory, the raw comparison reports exact `NSMenu`
and `NSMenuItem` instance layouts, including flag type encodings. The menu
fixture compiled and linked with this framework; it was not run in a guest.

Follow-up selector evidence comes from the same Tahoe cache and extracted
AppKit image: `ipsw class-dump` exposes `isHidden`, `setHidden:`,
`isAlternate`, `setAlternate:`, `state`, and `indentationLevel` on
`NSMenuItem`. Rizin confirms the hidden bit at byte offset `0x5c`, bit 10,
and the alternate bit at offset `0x5c`, bit 11. `setState:` reads/writes the
two-bit state field beginning at bit 21. Local hidden/alternate/state storage
uses those exact Tahoe bitfields; indentation remains associated because the
public Tahoe property is not a direct ivar in this instance layout.

The same dump confirms `+[NSMenuItem separatorItem]` at `0x7ff806dbe15f`
and `-[NSMenuItem isSeparatorItem]` at `0x7ff806da3259`. Rizin confirms the
readonly query reads bit 9 from `_miFlags` at offset `0x5c`. The local factory
creates a disabled, actionless item and sets that bit. Menu transfer removes
the identical item from its previous owner first; removal clears ownership
only when that exact item was present.
