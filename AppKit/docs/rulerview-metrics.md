# NSRulerView metrics

`baselineLocation` reads the ruler's bounds origin on its measured axis:
horizontal rulers return `y`, and vertical rulers return `x`. Horizontal
rulers are flipped. Vertical rulers inherit the scroll view's flipped state,
or return false after the weak scroll-view link is cleared. `requiredThickness`
always includes accessory reservation; Tahoe adds eight points on the main
thread and uses rule plus marker reservation on the other path.

`drawHashMarksAndLabelsInRect:` now draws clipped major/minor ticks and numeric
labels for Inches, Centimeters, Picas, and Points. Major spacing uses a
1/2/5-style interval near 64 points, with four subdivisions. Tick zero follows
`originOffset`; the implementation returns without drawing for unknown units,
invalid geometry, or a missing graphics context. Vertical labels remain
horizontal, and client-view scaling and native marker geometry are still TODO.

## Tahoe static evidence

Reference cache: `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`).
Disassembly input: `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).

`ipsw class-dump` confirms the three accessors and their return types.
Rizin inspection of `-[NSRulerView baselineLocation]` at `0x7ff807160fe3`
shows a bounds read followed by orientation-based selection of the first or
second origin coordinate. `-[NSRulerView requiredThickness]` at
`0x7ff80715f106` adds the accessory reservation and branches between a fixed
eight-point path and rule-plus-marker thickness. `-[NSRulerView isFlipped]` at
`0x7ff807159b5d` returns true for horizontal orientation and otherwise reads
the weak scroll-view link and forwards `isFlipped`. This is static code-shape
evidence; the fixture is compiled but has not been run against a guest.

`ipsw class-dump` reports `-[NSRulerView drawHashMarksAndLabelsInRect:]` at
`0x7ff80715f511`. Rizin inspected that method in the same extracted AppKit
artifact. Its implementation is a large document-aware drawing routine using
the ruler content view and helper methods for hash spacing, locations, and
labels. The local tick interval and four supported unit conversions are
repository behavior; the reference inspection does not establish visual
equivalence. The fixture checks that unknown units and an absent graphics
context are safe, but it has not been run in a guest.
