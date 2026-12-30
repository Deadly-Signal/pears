# NSView ivar layout

The repository NSView declaration now contains all 137 Tahoe ivars from
offset `0x20` through `0x210`, with a 536-byte instance size. `NSView.m` uses
the measured `_superview`, `_frame`, `_bounds`, and `_subviews` fields; mask,
hidden, and other pear-owned mutable state remains associated storage.

Reference evidence is Tahoe 26 build 25G229 x86-64h. The exact reference
inventory is `temp/abi-pass-next-ten-final-raw/tahoe/first-window-abi.json`;
its NSView record contains each ivar's name, offset, size, alignment, and raw
Objective-C type encoding. The class declarations were also read from
`temp/first-window-ipsw-nsview-current.txt` using
`ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSView --re -V`.

Rizin inspected `setBounds:` at `0x7ff806e32f8b` and confirmed the reference
loads `_bounds` at offset 104. `addSubview:` at `0x7ff806def0b2` loads
`_subviews` at offset 136. Both addresses came from the same cache class dump;
the disassembly artifact was `temp/extracted/AppKit`.

The current repository target artifact
`AppKit/build/abi-pass-current-layout/AppKit.framework/Versions/C/AppKit`
(SHA-256 `0b32a916b5e7a08d78f57c5dbb53942e851e71f8c351909c2f43c06f02f25528`)
was inventoried into `temp/abi-pass-current-layout-verified-raw/pear-raw.json`.
The current exact Tahoe comparison reports 137/137 NSView ivars, including all
names, offsets, sizes, alignments, and encodings. The cross-build also compiled
and linked the `nsview_autoresizing.m` instance-size and selected-offset
fixture; it was not run in a guest.
`nsview_autoresizing.m` also checks the instance size, direct ivar count,
selected offsets, and encodings at runtime. The `NSClipView` and
`NSTableRowView` headers temporarily use a private superclass spelling for
NSView's `_backgroundColor` slot while those subclasses declare their own
same-named Tahoe ivar. Their raw target ivars remain at offsets `0x280` and
`0x250` respectively, and NSView's runtime ivar remains at `0x1a8`.
