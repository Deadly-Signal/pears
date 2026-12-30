<!-- SPDX-License-Identifier: MIT -->
# NSBox rendering

NSBox keeps its state in Objective-C associations so its NSView ABI layout does
not change. The implementation provides bounded border and title rectangles,
opaque fill handling, a split border around title geometry, line/bezel/groove
frame drawing, and display invalidation
when visual properties change. Non-finite and negative border widths normalize
to zero. Transparent boxes skip fill drawing.

Title geometry is a stable estimate based on the current title string length.
Text shaping and actual title glyph drawing remain TODO until this framework's
string drawing surface is available. Border color defaults to gray and fill
color to the control background color.

## Tahoe evidence

Static evidence was collected from `temp/dyld-local/dyld_shared_cache_x86_64h`
with `ipsw class-dump ... AppKit --class NSBox --re -V`, and disassembly from
the exact extracted artifact `temp/extracted/AppKit` with Rizin. The inspected
cache SHA-256 is
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`; the
extracted AppKit SHA-256 is
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.

The cache declares `drawRect:` at `0x7ff807043ea8`, `borderRect` at
`0x7ff80704f833`, and `titleRect` at `0x7ff8070dcd3b`. Rizin shows `drawRect:`
dispatching to the visual provider with the dirty rectangle. `borderRect`
likewise delegates to its provider and returns zero when unavailable. These
addresses and hashes identify reference behavior only; they do not claim full
runtime compatibility for this reimplementation.
