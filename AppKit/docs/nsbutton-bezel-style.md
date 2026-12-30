# NSButton bezel styles

`NSButton` now exposes Tahoe's `NSBezelStyle` property as an out-of-line
associated value, preserving the class's existing ivar extent. Its getter and
setter use the Tahoe `Q` method encodings. The header provides automatic,
rounded, regular/thick square, disclosure, shadowless, circular/help,
textured, recessed, round-rect, and inline style values, plus the modern
`NSBezelStyle*` aliases. These are compile-time enum constants, not individual
dyld exports. Numeric values and legacy aliases were cross-checked against the
open PureDarwin declaration at
`pearOS-XNU-Edition/third_party/PureDarwin/src/Frameworks/AppKit/NSButtonCell.h`;
no implementation code was copied from that file.

The local renderer now draws rounded, square, circular, textured, recessed,
and inline bezel forms, using the existing pressed and focus states. Turning
`bordered` off suppresses the bezel. Unsupported values normalize to
`NSBezelStyleAutomatic`. These visual forms are local approximations: they do
not yet reproduce Tahoe's appearance, control-size, accent-color, or dynamic
appearance machinery and have not been guest-rendered.

Tahoe 25G229 x86-64h `ipsw class-dump` reports `bezelStyle` at
`0x7ff806f297c0` and `setBezelStyle:` at `0x7ff806e2349c`, both with the
`unsigned long long` ABI type. Rizin inspection of
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`) shows
both methods forwarding through `NSControl._cell`. The local implementation
stores the style out of line and draws the style in `NSButton.drawRect:`.
`AppKit/tests/controls.m` checks aliases, round trips, and invalid-value
fallback; the fixture is compiled and linked, not guest-run.
