# NSView autoresizing

The view layer implements the six `NSViewAutoresizingMask` segments. On a
parent bounds change, each child receives the bounds-size delta distributed
among its flexible leading margin, size, and trailing margin in proportion to
their prior lengths. With zero total flexible length, the delta is split evenly
among flexible segments. A bounds-origin-only change leaves child frames
unchanged, preserving the scrolling coordinate semantics of `bounds`. Fixed-mask
children retain their frames.

Reference evidence is Tahoe 26 build 25G229 x86-64h. The class dump
`temp/first-window-ipsw-nsview-current.txt` exposes the `autoresizingMask`,
`resizeSubviewsWithOldSize:`, and `resizeWithOldSuperviewSize:` declarations.
The direct query was
`ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSView --re -V`.
In the exact extracted artifact `temp/extracted/AppKit`, rizin inspection found
`resizeSubviewsWithOldSize:` at `0x7ff806e18cd5`; it enumerates subviews and
passes the old parent size into their resize handling. The associated
`resizeWithOldSuperviewSize:` at `0x7ff806e19382` contains layout-engine and
autoresizing-constraint branches. Its `_NSViewAutoSizeView` helper at
`0x7ff806e1975a` consumes the six-bit mask and old/new rectangles. That
implementation is substantially broader than this slice. Repository behavior
is implemented in `AppKit/src/NSView.m`; static declarations and reference
disassembly do not establish runtime parity.

`AppKit/tests/nsview_autoresizing.m` covers proportional distribution, origin
shifts with and without size changes, zero-length flexible segments, nested
view propagation, size-only flexibility, and fixed children. The fixture is
compiled and linked by `AppKit/scripts/build-responder.sh`.
