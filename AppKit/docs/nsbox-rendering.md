<!-- SPDX-License-Identifier: MIT -->
# NSBox rendering

NSBox keeps its state in Objective-C associations so its NSView ABI layout does
not change. The implementation provides bounded border and title rectangles,
opaque fill handling, a split border around title geometry, line/bezel/groove
frame drawing, and display invalidation
when visual properties change. Non-finite and negative border widths normalize
to zero. Transparent boxes skip fill drawing.

Title width and height use CoreText line metrics. Glyphs are drawn with clipping
to `titleRect`, preserving the configured font's PostScript name and point size
when supplied. The read-only `titleCell` is stored out of line, tracks title
and font updates, and exposes `NSCell.alignment` for left, center, and right
title placement. Border color defaults to gray and fill color to the control
background color. Tahoe visual-provider delegation, style-specific typography,
and provider border metrics remain unimplemented.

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
likewise delegates to its provider and returns zero when unavailable. `titleCell`
at `0x7ff807e4d987` loads the `_titleCell` ivar at offset `0x268` and returns
it autoreleased. `setTitleFont:` is at `0x7ff807e4d8c6`; both addresses were
cross-checked with `ipsw dyld a2s`. The repository keeps its compatibility
title cell in an associated object to avoid changing the local view layout.
These addresses and hashes identify reference behavior only; they do not claim
full runtime compatibility for this reimplementation.
