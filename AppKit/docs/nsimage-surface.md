# NSImage and NSImageView surface

`NSImage` now matches all 12 Tahoe ivars by name, offset, size, alignment, and
type encoding. The `NSEdgeInsets` declaration is shared with `NSClipView` to
keep `_capInsets`'s exact encoded struct type. The local CGImage wrapper stays
behind the exact `_reps` protocol-typed field.

`NSImageView` retains its Tahoe 632-byte instance layout and five direct
ivars. Its image presentation supports proportional-down, independent-axis,
unscaled, and proportional-up-or-down sizing; all nine alignment positions;
and photo, gray-bezel, groove, and button frame styles. Invalid mode values
fall back to center alignment, proportional-down scaling, or no frame.
Appearance-aware frame colors remain a TODO while the appearance pipeline is
incomplete.

The reference is Tahoe 26 build 25G229 x86-64h. The exact local cache is
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`); its
extracted AppKit is `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`). `ipsw
class-dump` recorded NSImage and NSImageView declarations in
`temp/ipsw-nsimage-current.txt` and `temp/ipsw-nsimageview-current.txt`.
Rizin inspected Tahoe `-[NSImageView drawRect:]` at `0x7ff806f0a610` in the
extracted AppKit; it dispatches drawing through the control cell or its
superclass path. The repository's selected subset currently draws the image
surface directly and does not yet implement Tahoe's full cell, symbol,
placeholder, editing, or appearance behavior.

The current exact repository target is
`AppKit/build/image-surface-followup/AppKit.framework/Versions/C/AppKit`
(SHA-256
`8390608eb07d4722138b2629378dda0c9b9dffb14d14bdce15208a79298633b6`). The
reference and target inventories and comparison are under
`temp/abi-pass-image-surface-final-raw/`. All 184 selected encodings match;
16 of 19 selected class layouts match fully and all 19 match memory layout.
The all-method inventory in
`temp/abi-pass-image-surface-final-inventory.json` records 325 exact unique
signatures and preserves Tahoe AppKit, external, mixed, and unknown
provenance separately. The desktop name audit in
`temp/abi-pass-image-surface-final-desktop.tsv` was regenerated against this
same target; its sidecar contains the target hash. It finds 71 direct and 8
UIFoundation-reexported Finder names, with none missing from the inspected
closure. These static and host checks do not establish guest rendering.

The full PureDarwin framework cross-build compiled and linked the image
surface fixture. The host window suite passed after the changes. No guest was
booted and the Objective-C image fixture was not executed.
