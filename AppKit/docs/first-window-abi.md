# First-window ABI inventory

## Scope

Reference: local macOS 26.7 build 25G229, x86-64h dyld split cache,
AppKit `Versions/C`. This is a **static metadata inventory**, not evidence
that pearOS implements or can load this ABI. The expanded 31-class slice
covers the first-window responder, view, event, image, control, and menu
surface plus alerts, boxes, path controls, status-bar items, toolbars, and
window controllers. Keep generated reference artifacts in `temp/` rather than
committing Apple images, dumps, or generated metadata.

## Reproduce

```sh
./AppKit/scripts/inventory-first-window.sh \
  temp/dyld-local/dyld_shared_cache_x86_64h temp/extracted/AppKit temp/first-window
jq '.classes | to_entries | map({class:.key, superclass:.value.superclass,
  instance_size:.value.instance_size, ivars:(.value.ivars|length),
  instance_methods:(.value.instance.methods|length),
  class_methods:(.value.class.methods|length)})' temp/first-window/first-window-abi.json
OBJC_TEST_CACHE="$PWD/temp/dyld-local/dyld_shared_cache_x86_64h" \
OBJC_TEST_IMAGE="$PWD/temp/extracted/AppKit" \
  python3 -m unittest discover -s tests -p test_appkit_first_window_abi.py -v
```

The first command creates a schema 9 JSONL inventory and a smaller JSON report.
`appkit-abi` requires all nineteen classes, both method sides, ivars, protocol lists,
and a schema 9 image header; malformed or incomplete input fails. The report
retains selector type encodings and supplying image paths for each method and
protocol list. List entries, not unique selectors, are counted: categories can
contribute duplicates or alternate signatures. Superclass inheritance is not
flattened, and this does not include exported C symbols or inherited methods.

Compare every unique local signature in those classes with the cache report:

```sh
cargo run --release --manifest-path tools/appkit-abi/Cargo.toml --bin compare-inventory -- \
  temp/first-window/first-window-abi.json temp/abi-pass-next-window-final-raw/pear-raw.json
```

The command emits machine-readable JSON. Add `--format=summary` for a concise
count report or `--format=both` for both. Reference-only signatures retain
their supplying image paths and split into Tahoe AppKit, known external,
mixed-source, and unknown provenance. External reference contributions are
not counted as missing local AppKit runtime implementations. The local
`source` field retains its class/category owner from `raw-methods`.

## Observations

The previous 50-selector raw comparison against repository build
`nscolor-palette` found matching encodings for all selected entries. The
expanded 101-entry slice includes
`NSView isFlipped`, point and rect conversion, hit testing, view hierarchy and
drawing, window frame movement, screen conversion and lifecycle, title accessors, pointer responder selectors,
and 19 selected `NSColor` factory, palette, component and drawing methods,
plus selected accessibility element, screen, panel, and view-controller
methods. This is static
metadata evidence, not class layout, complete selector coverage, or live ABI
compatibility. The current repository-built responder framework matches all
101 previously selected raw encodings; `orderOut:` has now been added as entry
102 and needs a refreshed exact-binary comparison. The scanner permits a missing category section, but still
requires a class-list section.

| Class | Superclass | Instance size | Ivars | Instance / class method entries |
|---|---|---:|---:|---:|
| NSApplication | NSResponder | 332 | 43 | 915 / 39 |
| NSAccessibilityElement | NSObject | 8 | 0 | 333 / 1 |
| NSButton | NSControl | 640 | 7 | 254 / 31 |
| NSColor | NSObject | 8 | 0 | 218 / 705 |
| NSControl | NSView | 593 | 14 | 291 / 14 |
| NSEvent | NSObject | 184 | 15 | 234 / 73 |

The 25G229 x86-64h reference lays out `NSEvent` as 15 ivars with a 0xb8
instance extent: `_location` (0x08, 0x10), `_modifierFlags` (0x18, 0x04),
weak `_window` (0x20, 0x08), `_windowNumber` (0x28, 0x08), `_data` (0x30,
0x38), `_eventRef` (0x68), `_type` (0x70), `_timestamp` (0x78), `_viewRoot`
(0x80), `_context` (0x88), `_cgEventRef` (0x90), `_touches` (0x98),
`_touchContextId` (0xa0), `_touchDevice` (0xa8), and
`_previousCoalescedTouches` (0xb0), with pointer/integer/double fields 8 bytes.
Evidence: `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit
--class NSEvent --re -V`; Rizin at `0x7ff806f1dfd3` confirms `window` loads
the weak slot at `self+0x20` and consults `_windowNumber` at `self+0x28`.
| NSGraphicsContext | NSObject | 8 | 0 | 26 / 20 |
| NSImage | NSObject | 156 | 12 | 566 / 417 |
| NSMenu | NSObject | 56 | 6 | 783 / 89 |
| NSMenuItem | NSObject | 160 | 18 | 639 / 78 |
| NSClipView | NSView | 712 | 12 | 143 / 12 |
| NSScreen | NSObject | 312 | 1 | 96 / 42 |
| NSPanel | NSWindow | 513 | 0 | 24 / 2 |
| NSResponder | NSObject | 32 | 3 | 477 / 11 |
| NSScrollView | NSView | 1167 | 91 | 418 / 20 |
| NSTextField | NSControl | 800 | 31 | 285 / 35 |
| NSView | NSResponder | 536 | 137 | 2,403 / 110 |
| NSViewController | NSResponder | 116 | 16 | 341 / 5 |
| NSWindow | NSResponder | 513 | 54 | 2,378 / 124 |

The six window and input classes have 6,810 method entries, of which 1,667 are attributed to
non-AppKit images. Provenance covers 96 distinct image paths; it matters
because the cache has merged category contributions. Sizes are class-RO
metadata values, **not** a claim about allocation alignment or live layout.
`NSColor` and `NSAccessibilityElement` add 1,257 entries; the screen, panel,
and view-controller classes add 510. `NSAccessibilityElement` uses
associated storage so its selected attributes do not change Tahoe's eight-byte,
no-ivar layout; its parent link uses a weak-to-weak map. This covers the
selected accessors only, not the full `NSAccessibility` protocol or runtime
bridge. `NSScreen` preserves Tahoe's 312-byte size and `_state` offset while
exposing server-backed single-display geometry. `NSPanel` stores selected
flags out of line to preserve its zero-ivar 513-byte layout. `NSViewController`
preserves Tahoe's 116-byte size and measured ivar offsets and supports
controller containment; nib loading remains unimplemented.
The release tool reads the 101 MB schema 9 inventory in about 1.3 seconds
on this host.

The independently generated `ipsw class-dump` for `NSWindow` confirms
`close`, `makeKeyAndOrderFront:`, and the four-argument
`initWithContentRect:styleMask:backing:defer:` exist. It also confirms
`orderOut:` with raw encoding `v24@0:8@16`. `NSWindow orderOut:` now uses the
existing window backend visibility transition, so ordering out does not
destroy the window or its surface and a later order-front request can reuse
them. The selector is in the raw comparison fixture, but its encoding needs a
refreshed exact-binary comparison. This implementation is cross-build-only and
has not been guest-run.

The Tahoe `orderOut:` entry at `0x7ff807006cf4` in the extracted AppKit image
was inspected with `rizin`; it is a short symbol stub ending in an indirect
tail jump. It does not expose the implementation body, so this is address and
dispatch-shape evidence only, not behavior evidence for this repository's code.

The sibling pearOS stage currently has `Versions/C -> A`, but the open
AppKit dylib identifies itself as `Versions/A` with compatibility version
0.0.0; Tahoe's is `Versions/C` with compatibility version 45.0.0. This
path alias alone does not establish dyld compatibility. A host `llvm-nm -gU`
survey yielded 8,771 defined global symbols in the extracted Tahoe image
versus 1,095 in the staged pearOS image; counts are not a complete export
comparison and do not include Tahoe reexport resolution.

## Remaining before the ABI gate

### Repository-built ABI pass (2026-12-30)

The exact target artifact for this pass is the freshly cross-built
`AppKit/build/abi-pass-ownership/AppKit.framework/Versions/C/AppKit`
(x86_64 Mach-O, install name
`/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit`,
compatibility `45.0.0`, current `2685.70.102`; SHA-256
`ebf29182e627efdea840975a7fd2597344ef0952c4cf167a046307405d3070b2`).
It was built from this checkout using the PureDarwin 26.5 SDK and cached Tahoe
26.7 UIFoundation only as the link-time reexport input. The new 101-selector
raw comparison reports 101 matching encodings and zero mismatches in
`temp/abi-pass-ownership-raw/comparison.json`; this is static encoding evidence,
not layout or runtime compatibility. The exact-binary Dock/Finder import audit
in `temp/abi-pass-ownership-desktop.tsv` reports 79 Finder overlaps: 28 direct,
8 through the inspected UIFoundation reexport, and 43 absent; Dock has no
overlapping AppKit imports. The first-window executable cross-linked against
that framework and its load commands were inspected. The build script also
verified one UIFoundation reexport with no duplicate regular load. No guest
boot was performed in this pass. The next section supersedes this binary after
the selected controls, menu, and image implementations were linked.

### Selected Finder desktop surface

The latest repository binary is
`AppKit/build/abi-pass-next-three/AppKit.framework/Versions/C/AppKit`
(SHA-256
`c430a2cebbb9d6a3cfbc6cdd8d90e9e8c13320bea9a475d0c3e711a398dea718`).
The cross-build now links `NSControl`, `NSButton`, `NSMenu`, `NSMenuItem`,
`NSImage`, `NSImageView`, `NSBox`, `NSColorSpace`, `NSColorWell`, and
`NSBezierPath`, `NSSlider`, `NSTextField`, and `NSScrollView`, and produces
separate fixtures for controls, menus, images, boxes, color spaces, color
wells, Bezier paths, sliders, text fields, and scroll views. They are
cross-link fixtures, not runtime tests.

Tahoe schema 9 and `ipsw class-dump` confirm selected method declarations and
layouts for all three new classes: `NSColorSpace` is 40 bytes with four ivars,
`NSColorWell` is 688 bytes with 16 ivars, and `NSBezierPath` fields end at
offset 76 (80-byte aligned allocation). The source preserves those offsets.
The added classes match Tahoe schema-9 instance sizes and ivar tails: NSSlider
is 616 bytes with its two fields at 600/608; NSTextField is 800 bytes with 31
fields spanning offsets 600–792; NSScrollView is 1167 bytes with 91 fields
spanning offsets 536–1166. All 229 implemented non-generated methods across
thirteen classes match Tahoe raw encodings; the target method set is a subset
of the reference, with zero unmatched methods. See
`temp/finder-desktop-{reference,target}-next-three.tsv`. The 101 first-window
selector comparison matches with zero mismatches in
`temp/abi-pass-next-three-window-final/comparison.json`. The exact-binary
Finder audit finds 42 direct imports, eight via the inspected UIFoundation
reexport, and 29 missing (`temp/finder-desktop-imports-next-three.tsv`). This
is static name and encoding evidence, not runtime compatibility.

The menu slice now has title/tag/represented-object/submenu/target lookup,
indexed removal, direct action and string key-equivalent dispatch, plus
`update` as a documented no-op until a real application/delegate menu loop is
available. Key equivalents, pointer tracking, keyboard navigation, and
type-ahead are implemented in the local popup surface. `NSBox` keeps its
selected state out of line and draws its border and measured, clipped title;
visual-provider styling remains open.
`NSColorSpace` wraps named/device CoreGraphics spaces, but ICC profile import
and export return nil, and Adobe RGB/DCI-P3 have documented approximations.
`NSColorWell` synchronizes color and actions with the shared panel; external
pickers and persistence remain open. `NSBezierPath` now stores paths as `CGPath`, supports a
selected path-building and fill/stroke surface, and uses a scalar-record
secure archive; other path conveniences remain absent. `NSSlider` clamps its
numeric range and draws a basic track and knob; complete pointer and keyboard
tracking remains open.
`NSTextField` draws and lays out a basic field and now has an ANSI virtual-key
editing path with selection, deletion, callbacks, and Return commit; active
keyboard layouts and marked-text/IME input remain open. `NSScrollView` now
owns a document `NSClipView`, handles wheel deltas and live-scroll events, and
lays out local autohiding indicators with paging and thumb dragging; Tahoe
overlay controls and animation remain open. `NSBox` measures and draws a clipped title with its
title-cell font and alignment. `NSImage` decodes common file-backed formats
and draws representations. These fixtures are source evidence until the
incomplete SDK build and desktop/runtime acceptance can run.

### Toolbar and first-window follow-up

The exact target binary for this pass is
`AppKit/build/abi-pass-toolbar-firstwindow/AppKit.framework/Versions/C/AppKit`
(SHA-256
`1bbdbfc4a2f1eb80e66ffd340f9cd7615d029433adf18f62140c24241d178266`).
It was cross-built with the PureDarwin 26.5 SDK; cached Tahoe UIFoundation
served only as a link-time reexport input. Tahoe schema 9 and
`ipsw class-dump` report `NSToolbar` at 144 bytes with 17 ivars,
`NSToolbarItem` at 224 bytes with 25 ivars, and `NSToolbarItemGroup` at
292 bytes with nine additional ivars. That historical target binary covered
identifier arrays, insertion/removal, item ownership and state, and group
subitems and selection. It did not include later source changes for
customization, delegate-driven creation, or toolbar rendering. Current source
has partial delegate-driven item creation and a local allow-gated customization
panel; those changes need a fresh exact-binary comparison before they count as
runtime ABI compatibility.

The control slice dispatches `mouseDown:` to enabled control actions.
`NSControl` draws a basic background and optional border. `NSSlider` draws a
track and value-positioned knob with dirty-rect clipping and finite-geometry
guards, but has no pointer or keyboard tracking. Fixtures are cross-link
checks only. Against this exact binary, the 101 selected first-window raw
encodings report 101 matching encodings and zero mismatches. Finder import
classification is 45 direct, 8 through the inspected UIFoundation reexport,
and 26 absent (`temp/finder-desktop-imports-toolbar-pass.tsv`). Name overlap
does not establish runtime binding or behavior. No guest was booted.

### Alert and toolbar-item follow-up

The exact artifact is
`AppKit/build/abi-pass-desktop-followup/AppKit.framework/Versions/C/AppKit`
(SHA-256
`d380cfa449ff18aaa9519504a89f6f66d19b6a04cdb0165b86e142ab1d1c551b`).
The new `NSAlert`, `NSMenuToolbarItem`, and `NSSearchToolbarItem` classes and
fixtures were cross-built. `ipsw class-dump` of the repository binary confirms
the `NSAlert` ivar tail ends at offset `0x138` (320-byte instance), while both
toolbar subclasses end at `0x118` (280 bytes). The toolbar-item subclass fields
that shadow inherited `_image`/`_title` use distinct internal ivar names at the
same offsets, because Clang rejects duplicate inherited ivar names; reflective
ivar-name parity is therefore not exact. Search-width property pairs currently
share their Tahoe-declared backing slot.

The alert stores message/informative text, buttons, help/delegate/accessory and
suppression state. Attributed text preserves the attributed object while
mirroring its string into the text field. It does not create or show a modal
panel: `runModal` returns zero and sheet completion is immediate. The toolbar
item classes expose selected menu and search state, but no toolbar controls,
search field UI, or delegate validation flow. These results are link/static
checks only.

The exact-binary Finder audit now reports 48 direct, 8 reexported, and 23
missing names (`temp/finder-desktop-imports-followup.tsv`). Raw comparison of
the first-window slice remains 101 matching encodings with zero mismatches
(`temp/abi-pass-desktop-followup-raw-final2/comparison.json`). Tahoe method
encoding comparison for the newly implemented class methods found 87 matching
entries and no non-generated mismatches; one generated `NSAlert .cxx_destruct`
entry is not in the reference method list. No guest was booted.

### Table and tab model follow-up

The latest exact artifact is
`AppKit/build/abi-pass-model-items/AppKit.framework/Versions/C/AppKit`
(SHA-256
`142c5baefc62c3897cdbec9accd17f4a4021ac3f3ceed54b5eb74995a0227b54`).
Tahoe 25G229 `ipsw class-dump` evidence is stored at
`temp/tahoe-model-items-ipsw.txt`; the repository binary dump is
`temp/repository-model-items-ipsw.txt`. `NSTableColumn` preserves 12 ivars and
the final field at offset `0x68` (112-byte instance); `NSTabViewItem` preserves
13 ivars and the final field at offset `0x88` (144-byte instance). The source
also provides width clamping, selected column state, tab-item state, and basic
NSCoding methods. Coding keys are a local bounded format, not a claim of keyed
archive compatibility with Tahoe.

Both fixtures cross-link into the exact framework. The selected Tahoe schema
comparison found 50/50 method encodings matching; the first-window slice
remains 101/101 matching. Finder import classification is now 50 direct, 8
reexported, and 21 absent (`temp/finder-desktop-imports-model-items.tsv`).
The table and tab implementations are models only: table layout/data-source
rendering, tab switching, and view-controller integration remain unimplemented.
The host window suite and AppKit progress check passed; no guest was booted.

### Segmented control and superclass-layout correction

Tahoe 25G229 class dumps from the shared cache are recorded in
`temp/tahoe-nsresponder-ipsw.txt`, `temp/tahoe-nsview-ipsw.txt`, and
`temp/tahoe-nssegmentedcontrol-ipsw.txt`. The repository artifact is
`AppKit/build/abi-pass-segmented/AppKit.framework/Versions/C/AppKit`
(SHA-256
`cb4773181e5eea091dd979e27cc81a9173b394b24349116ee2225103ff646f6d`).
`NSResponder` now reserves its Tahoe three-pointer layout; `NSView` preserves
the frame/bounds/subviews offsets and reserves its remaining Tahoe instance
extent. This moves the exact existing `NSControl` field slice to offsets
`0x218`–`0x250`. `NSSegmentedControl._scAux` lands at Tahoe's `0x258`, with
the same 0x260-byte total instance size. The opaque `NSView` tail is a size and
subclass-offset reservation, not full reflection parity for every Tahoe view
ivar or behavior.

`NSSegmentedControl` provides bounded segment count, label/image, selection,
enabled, tag, width, menu, tooltip, style, tracking, and factory state. It does
not render segments, track pointer/keyboard input, or provide glass/compression
behavior. Tahoe encoding comparison found 40 matching methods; the only
unlisted generated method is `.cxx_destruct`. The selected first-window
comparison remains 101/101. Finder imports now classify as 51 direct, 8
reexported, and 20 absent (`temp/finder-desktop-imports-segmented-final.tsv`).
Host tests and progress checks pass; no guest was booted.

The subsequent `NSVisualEffectView` slice uses the Tahoe field order beginning
at offset `0x218`, ending with `_materialCornerRadius` at `0x270` and
`_useContinuousCorners` at `0x27c`. Its group-name and corner properties use
Tahoe's private getter/setter selectors. It stores material, blending, state,
mask, emphasis, and group state only; it does not composite or render material
layers.

The exact final artifact is
`AppKit/build/abi-pass-visual-effect/AppKit.framework/Versions/C/AppKit`
(SHA-256
`d525f31ca0b7302ee6204e6ea07eafe7cfcc2663aa1ec07cd5141765406cc2dc`).
`ipsw class-dump` confirms `NSResponder` slots at `0x8`, `0x10`, and `0x18`,
`NSView` frame/bounds/subviews at `0x48`, `0x68`, and `0x88`, `NSControl._aux`
at `0x218`, `NSSegmentedControl._scAux` at `0x258`, and the visual-effect
fields at their Tahoe offsets. The selected first-window slice is still
101/101. The 66 selected methods across segmented and visual-effect classes
have 64 Tahoe encoding matches; the two unlisted entries are compiler-generated
`.cxx_destruct` methods. Finder reports 53 direct, 8 reexported, and 18 absent
imports in `temp/finder-desktop-imports-visual-effect-final.tsv`. Host checks
and the progress check passed. No guest was booted.

### Table-cell geometry follow-up

The exact artifact is
`AppKit/build/abi-pass-table-cell/AppKit.framework/Versions/C/AppKit`
(SHA-256
`e4a769a8da579f4940b5418d507cb0239879968365ae20cfc177f17076b09754`).
Tahoe `ipsw` metadata places `NSTableCellView`'s five pointer fields at
`0x218`–`0x238`, row/background styles at `0x240`/`0x248`, and flags at
`0x250`; the repository class dump matches those offsets. Added `NSView`
frame, origin, and size setters with bounds-size tracking, then implemented
table-cell child attachment and image/text layout. The targeted 18 `NSView` /
`NSTableCellView` selector encodings match Tahoe, and all 101 first-window
encodings still match. Finder imports classify as 55 direct, 8 reexported,
and 16 missing (`temp/finder-desktop-imports-table-cell.tsv`). This is static
and host evidence only; real row rendering, selection, and data-source behavior
are not implemented.

### Popup-button menu model

The exact artifact is
`AppKit/build/abi-pass-popup-table/AppKit.framework/Versions/C/AppKit`
(SHA-256
`d1a2aea31095134179b8964d41ba507f7aabfbe1ba61c7cd9d815757279bf91f`).
Tahoe `ipsw` class dumps confirm `_pbFlags` at `0x280` and the complete
`NSTableCellView` field layout at `0x218`–`0x250`. `NSPopUpButton` delegates
item management to `NSMenu`, stores selection against its current menu, keeps
the title synchronized when configured to use the selected menu item, and
supports bounded selection/navigation state. The 63 selected methods across
`NSPopUpButton` and `NSTableCellView` all match Tahoe schema 9 encodings.
The first-window comparison remains 101/101. Finder import classification is
57 direct, 8 reexported, and 14 absent in
`temp/finder-desktop-imports-popup-table.tsv`. The fixtures cross-link only:
native popup presentation/tracking, pulls-down appearance, and full item
validation remain unsupported; table rendering and data-source behavior also
remain open.

### Table-row state and reuse

The final artifact
`AppKit/build/abi-pass-table-row/AppKit.framework/Versions/C/AppKit` has
SHA-256
`da234c5eea7a2a863f5868cabc23d23f0f908a54c2d568acc2d0dbac6450ed36`.
Tahoe `ipsw` confirms the row's pointer/scalar fields through `0x2a8`, flags
beginning at `0x2b0`, and `rowViewType` at `0x2c0`; the repository dump matches
these offsets and total extent. The model stores selection, adjacency, drop,
grid, background, tint, and reuse state, with bounded alpha/indentation inputs.
All 55 selected `NSTableRowView` methods match Tahoe schema 9, and the
first-window slice remains 101/101. Finder imports classify as 59 direct,
8 reexported, and 12 missing
(`temp/finder-desktop-imports-table-row.tsv`). The fixture cross-links but has
not run in a guest. Row selection/material compositing, separator drawing,
column geometry, and drag/drop rendering are still unimplemented.

### Cell base classes and table-header sorting state

The final combined artifact
`AppKit/build/abi-pass-table-header/AppKit.framework/Versions/C/AppKit` has
SHA-256
`00c93ebd3ba8d02f80f7a64aca4ddd30a679aa90c280a0a001defd871a8d8274`.
Tahoe `ipsw` confirms `NSCell` storage through offset `0x9c`, `NSActionCell`
slots at `0xa0`–`0xb8`, and `NSTextFieldCell` fields at `0xc0`–`0xf0`;
`NSTableHeaderCell` adds no ivars. Repository class dumps preserve those
offsets. The source ivar corresponding to `NSActionCell._controlView` is named
`_actionControlView` because Clang rejects a duplicate inherited ivar name;
its ABI offset and `controlView` accessors match Tahoe.

The new cell base classes store basic string/object, enabled/editable/selectable,
target/action/tag, text/background color, draws-background, bezel, and alignment
state. `NSTableHeaderCell` stores sortable/indicator/highlight state and returns
a bounded indicator rectangle. Of 45 selected methods across the four classes,
42 match Tahoe; the three unlisted methods are compiler-generated destructors.
The combined first-window slice remains 101/101. Finder reports 61 direct,
8 reexported, and 10 absent imports in
`temp/finder-desktop-imports-table-header.tsv`. Cell editing/layout/drawing,
table-header glyph rendering, and RTL-specific sort geometry remain incomplete;
fixtures only cross-link and were not guest-run.

### Local pasteboard and split-item state

The freshly linked artifact
`AppKit/build/abi-pass-paste-splititem/AppKit.framework/Versions/C/AppKit`
has SHA-256
`d240a8d5888199442e274301a8a06c70cd6f42d731774d6a4c017ab82b3b887f`.
Tahoe `ipsw` class dumps and the repository dump confirm all eight declared
`NSPasteboard` ivars at `0x08`–`0x40` and `NSSplitViewItem` fields through the
flags word at `0x98`. The local pasteboard supports named/general identity,
declared type listing, clear/change count, and in-process string/data/property
list values. It does not implement the system service, cross-process transport,
promised data, security scopes, or conversion. The split-item slice implements
factory behaviors, thickness constraints, appearance, collapse flags, and
accessory controller arrays; it does not drive an owning split-view layout or
animations. The exact-binary raw-method check reports 84/85 selected methods
matching Tahoe schema 9; the only unlisted method is the compiler-generated
`NSPasteboard` destructor. The first-window comparison is 101/101 in
`temp/abi-pass-paste-splititem-raw-final/comparison.json`. Finder classification is 63 direct,
8 reexported, and 8 absent in
`temp/finder-desktop-imports-paste-splititem.tsv`. Both fixtures cross-link;
they were not guest-run. This remains static evidence, not runtime or
desktop-visible compatibility.

### Split-view controller item management

The rebuilt artifact
`AppKit/build/abi-pass-splitcontroller/AppKit.framework/Versions/C/AppKit`
has SHA-256
`474952795ab9c7c804a48f316062176aa80bd3ab544a4550cb8beda1fea6c781`.
Tahoe and repository `ipsw` dumps agree on `NSSplitViewController`'s inherited
base extent and added slots at `0x78`–`0xa8`, including the five-bit flag word.
The implementation provides validated item-list replacement, stable lookup by
view controller, duplicate-safe add/insert/remove, bounded inline-sidebar size,
and divider/window-minimum state. Its fixture cross-links and verifies the
state model. Of 24 selected methods, 23 encodings match Tahoe; the extra is a
compiler-generated destructor. The combined first-window methods remain
101/101, and Finder overlap is 64 direct, 8 reexported, and 7 missing in
`temp/finder-desktop-imports-splitcontroller.tsv`.

This is not full split-view behavior: `loadView` creates a plain `NSView`,
the `NSSplitView` property is only stored, child-controller containment is not
synchronized, and divider layout, resize constraints, overlay, edge reveal,
and animation are not implemented. No guest was booted.

### Split-view geometry and controller integration

The current artifact
`AppKit/build/abi-pass-splitview/AppKit.framework/Versions/C/AppKit` has
SHA-256
`9d4a3c9a6f88881d13607cfe3fd7df48affe5fd96992f974d541517644e0e9fd`.
Tahoe `ipsw` confirms `NSSplitView` begins after the `NSView` extent at
`0x218`, with arranged subviews at `0x280`, sidebar minimum at `0x2d0`, and
its 39-bit state word at `0x320`; the repository dump has matching offsets.
The implementation now provides arranged-subview bookkeeping, orientation,
thin/thick/pane-splitter divider thickness, equal pane allocation on layout and
resize, and bounded divider repositioning. `NSSplitViewController` creates the
split-view as its loaded view and synchronizes item view insertion/removal.
All 30 selected `NSSplitView` method encodings match Tahoe; the combined
first-window slice remains 101/101. Finder classification remains 64 direct,
8 reexported, and 7 absent in
`temp/finder-desktop-imports-splitview.tsv`.

This geometry is deliberately partial: it does not honor delegate sizing
priorities, min/max pane constraints, collapsed or overlaid items, autosave,
live-resize behavior, drag tracking, accessibility splitters, or actual divider
drawing. The fixtures cross-link only and no guest was booted.

### Tab-view controller state and child-view switching

The exact artifact
`AppKit/build/abi-pass-tabcontroller/AppKit.framework/Versions/C/AppKit`
has SHA-256
`1f966553b032388688b24365a79ef8b4874f27852a55ac03e900d2f08bbeeedd`.
Tahoe and repository `ipsw` dumps agree on `_tabView` at `0x78`,
private storage at `0x80`, and selection flags at `0x88`. The controller
supports deduplicated tab-item replacement, insertion/move/removal, selection
index tracking, child-controller lookup, and showing only the selected child
view in its root view. All 23 selected methods match Tahoe; the additional
entry is its compiler-generated destructor. The combined first-window slice
remains 101/101 in
`temp/abi-pass-tabcontroller-raw-final2/comparison.json`, and Finder
classification is 65 direct, 8 reexported, and 6 missing in
`temp/finder-desktop-imports-tabcontroller.tsv`.

This is not an `NSTabView` implementation: no tab chrome, tab bar, window-tab
integration, transition animation, or actual title propagation is provided.
The fixture cross-links only and no guest was booted.

### Drag-item and image-component state

The exact artifact
`AppKit/build/abi-pass-draggingitem/AppKit.framework/Versions/C/AppKit`
has SHA-256
`4405712610b68436b48d72f8b2bcb32128281d046edb6644ab8fc5c36cbbfb1f`.
Tahoe and repository `ipsw` dumps match `NSDraggingImageComponent` storage at
`0x08`–`0x38` and `NSDraggingItem` storage at `0x08`–`0x48`. Component key,
contents, and frame state are implemented. Drag items preserve their writer,
local object, frame, component list, and lazy component-provider block; the
frame/contents initializer creates one component. Of 26 selected methods across
the two classes, 24 encodings match Tahoe; the remaining two are generated
destructors. The combined first-window slice remains 101/101 and Finder import
classification is 66 direct, 8 reexported, and 5 absent in
`temp/finder-desktop-imports-draggingitem.tsv`.

This is item state only: there is no pasteboard snapshot conversion, image
rendering, drag session, destination negotiation, or WindowServer drag
transport. The fixture cross-links only; no guest was booted.

### NSText string and selection state

The exact artifact
`AppKit/build/abi-pass-nstext/AppKit.framework/Versions/C/AppKit` has SHA-256
`f0c9dc05421df25b13f92b8e0c8a7e69ed144967a8b78cbdbd750c35acd3d3f9`.
Tahoe and repository `ipsw` confirm `NSText` keeps its single `_ivars` pointer
at `0x218` after `NSView`. The implementation provides copied string state,
bounded selected ranges, replacement/deletion, weak delegate storage, editing
flags, colors/font/alignment/writing direction, and min/max sizing state.
All 47 selected `NSText` method encodings match Tahoe; one additional selected
entry is the generated destructor. The combined first-window comparison stays
101/101 in `temp/abi-pass-nstext-raw-final/comparison.json`. Finder overlap is
67 direct, 8 reexported, and 4 absent in
`temp/finder-desktop-imports-nstext.tsv`.

This is not TextKit: layout, glyph/line geometry, rich-text import/export,
spelling, ruler UI, accessibility text ranges, and drawing remain incomplete.
The text fixture cross-links only; no guest was booted.

### NSWorkspace launch and query slice

The exact artifact
`AppKit/build/abi-pass-nsworkspace/AppKit.framework/Versions/C/AppKit` has
SHA-256 `40161664db20c608ef931d08b3d4be00e9730a9bb16f995d9efa2696a4a4e54d`.
The Tahoe and repository `ipsw` dumps agree that `notificationCenter` occupies
the sole instance slot at `0x8`. The implementation provides a synchronized
shared instance, notification-center access, eight label names/colors,
accessibility defaults, and LaunchServices-backed `openURL:` and default
application lookup. Rizin inspection of Tahoe `openURL:` showed URL validation
followed by `LSOpenFromURLSpec`; repository disassembly confirms the local
implementation rejects nil, calls `LSOpenCFURLRef`, and returns success iff
the OSStatus is zero. Its binary has a direct CoreServices dependency.

Of 32 selected class methods, 31 encodings match Tahoe; the remaining method
is its compiler-generated destructor. First-window encodings remain 101/101
in `temp/abi-pass-nsworkspace-raw-final/comparison.json`. Finder classification
is 68 direct, 8 reexported, and 3 missing in
`temp/finder-desktop-imports-nsworkspace.tsv`. The fixture cross-links only;
no guest was booted. Icon lookup, live accessibility preferences, current app
state, URL configuration details, and Finder activation are incomplete.

### NSBrowser state slice

The exact artifact
`AppKit/build/abi-pass-nsbrowser/AppKit.framework/Versions/C/AppKit` has
SHA-256 `3c97cf2a45c8c3059d8556fd3e48b5ff1726d5bd2f40d6246defda1910a53e17`.
Tahoe and repository `ipsw` class dumps agree on the NSBrowser instance layout:
the `_delegate` starts at `0x258`, and the final observation slot is at
`0x2f0`. The implementation adds basic stored property, selection, path, and
visible-column state. `ipsw`/schema-9 comparison finds 68 of 68 selected
NSBrowser method encodings matching Tahoe. Rizin inspection covered Tahoe
`setPath:` and the repository implementation; the fixture links against the
repository framework but is not guest-run.

On this artifact, the first-window raw encoding comparison remains 101/101.
Finder's name-only import audit is 69 direct, 8 reexported, and 2 absent;
the remaining names are `NSOpenPanel` and `NSOutlineView`. These static
comparisons do not establish runtime binding or desktop compatibility.
Delegate-driven row creation, real matrices/views, navigation, drawing,
autosave, and complete Tahoe path-selection behavior remain unimplemented.

### NSWindow instance layout

The build artifact
`AppKit/build/abi-pass-active-nswindow-layout/AppKit.framework/Versions/C/AppKit`
has SHA-256 `9a2db30e2b83417f64f2c6de34bd408249bd7eee673825ae69702d5a258cd6c9`.
`ipsw class-dump` against that exact binary matches the Tahoe reference on all
54 declared ivars: names, encodings/types, sizes and offsets match entry for
entry. The first responder starts at `0x20`, the content view at `0xc8`, the
window flags at `0xdc`, and `_frame` at `0xf0`; the final
`_dontPassResponderSearchBackToApp` byte is at `0x200`, ending at `0x201`
(513 bytes from instance offset zero). The Tahoe cache used for the reference
was `temp/dyld-local/dyld_shared_cache_x86_64h`
(SHA-256 `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`);
Rizin used `temp/extracted/AppKit`
(SHA-256 `398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
Pear-specific window, transport, surface, title, tracking and display state
now lives in an associated `PearsNSWindowState`, while native `_frame`,
`_contentView` and `_firstResponder` use their measured Tahoe fields. NSPanel
inherits the corrected base extent. This is static layout evidence; it does
not establish runtime compatibility for the rest of NSWindow's API.

### NSSavePanel and NSOpenPanel state

The exact artifact
`AppKit/build/abi-pass-openpanel-final/AppKit.framework/Versions/C/AppKit` has
SHA-256 `4ba9273d3b96ca28a6c4e33c66807ea9313dfbdc9a8a66f97d5f1c7a184c323c`.
After declaring the local `NSWindow` state in its public class interface,
repository `ipsw` shows all 29 Tahoe `NSSavePanel` ivar names at identical
offsets, from `_nameField` at `0x208` through `_lastReportedAccessorySize` at
`0x298`. `NSOpenPanel` adds no instance fields in either dump. Of the selected
methods, 84/84 for `NSSavePanel` and 17/17 for `NSOpenPanel` match Tahoe schema
9 encodings. The first-window slice remains 101/101.

The state model covers content types, URLs, directory and name state,
accessory/delegate references, tags, hidden-extension preferences, open-panel
file/directory/multiple-selection flags, and ubiquitous-content options.
Rizin comparison of Tahoe and repository `+[NSOpenPanel openPanel]` confirms
the default file/directory/multiple-selection/alias settings. `runModal`
returns cancellation and sheet completion is immediate; no document picker,
save service, file coordination, security-scoped URL handling, or delegate
validation is implemented. The `pears-nsopenpanel` fixture cross-links only.
The exact-binary Finder name audit is 70 direct, 8 reexported, and 1 absent
(`NSOutlineView`); Dock has no name overlap. No guest was booted, and import
overlap is not runtime compatibility.

### NSTableView and NSOutlineView state

The exact artifact
`AppKit/build/abi-pass-outline-final/AppKit.framework/Versions/C/AppKit` has
SHA-256 `4db269972841fa718e9af7f29bcbfdfbbd163413a4cf7bf5bb3a22d6ecace0cd`.
Tahoe declares `NSOutlineView : NSTableView`, with 28 subclass ivars from
`_numberOfRows` at `0x4e0` through `_ovFlags` at `0x5d0`. The repository
`ipsw` dump matches all 28 names and offsets. `NSTableView` begins its Tahoe
storage at `0x258` and ends at subclass extent `0x4e0`; this implementation
uses one opaque 648-byte reserve beginning at `0x251` to retain the same
rounded base extent. It is not field-by-field NSTableView ABI parity.

The implemented state covers table columns, data-source row counts, bounded
selection, row height, outline-column/indentation settings, and item expansion
bookkeeping. `ipsw`/schema-9 method checks match 23/23 selected NSTableView
encodings and 23/24 NSOutlineView encodings (the extra is compiler-generated
`.cxx_destruct`). The first-window slice remains 101/101, and Finder's static
name audit is now 71 direct, 8 reexported, and 0 missing. Rizin inspection
shows Tahoe `expandItem:` dispatching `expandItem:expandChildren:NO`; the
local method uses that same forwarding shape. `rowForItem:` still returns -1,
`itemAtRow:` returns nil, and outline expansion does not query a data source.
The fixture cross-links only; table rendering, row views, editing,
accessibility, drag/drop, and desktop runtime remain unverified/incomplete.

### Ten view, control, and transient UI slices

The exact artifact
`AppKit/build/abi-pass-next-ten-final/AppKit.framework/Versions/C/AppKit` has
SHA-256 `8560e2d592704cbafabf4e5f88264fcfb3c86dfc5258ab05982577bc0b330483`.
Tahoe and repository `ipsw` dumps match every declared ivar name/offset for
`NSClipView` (12), `NSCursor` (4), `NSProgressIndicator` (10), `NSPathControl`
(4), `NSTabView` (20), `NSWindowController` (9), `NSPopover` (16), `NSStepper`
(4), and `NSStatusItem` (20). `NSLevelIndicator` declares no subclass ivars
in either image. The first-window slice remains 101/101; the Finder name audit
remains 71 direct, 8 reexported, and 0 missing.

Schema-9 raw encoding checks match 224/240 local methods for these ten classes:
NSClipView 21/25, NSCursor 18/20, NSLevelIndicator 12/14, NSPathControl 29/30,
NSPopover 20/23, NSProgressIndicator 35/37, NSStatusItem 17/17, NSStepper
15/17, NSTabView 33/33, and NSWindowController 24/24. Remaining entries
include struct-encoding differences, a few local convenience methods, and
compiler-generated destructors; this is not complete class ABI compatibility.

The model slices cover clip/document geometry and bounded scrolling; progress
range/value and animation flags; path-control settings/items; tab item
ownership and selection; cursor hotspots, enter/exit flags, and a dynamic
push/pop stack; window-controller window/content-controller state; popover
configuration and anchor state; stepper bounds/increment/wrap state; level
thresholds/style; and status-item menu/visibility/target/action state.
Rizin inspection of Tahoe `NSWindowController -loadWindow` at
`0x7ff806f6276b` confirms the nib-loaded flag gate and use of private
`_moreVars`; the local fallback only constructs an empty window and does not
implement nib loading. Tahoe `NSStepper -_doSingleStep:` is at
`0x7ff8075ad1f7`; its cell/model delegation, tracking, and autorepeat are
missing locally. The Tahoe `NSLevelIndicator -setMaxValue:` at
`0x7ff807536e3c` delegates through the control cell; local value state is
bounded but does not reproduce that cell path. `NSStatusItem -setVisible:` at
`0x7ff807a6fd5c` reaches private visibility machinery; local visibility is
only a bit. All ten fixtures cross-link but have not been guest-run.

The local window-controller load sequence now sends `windowWillLoad` once,
before constructing its fallback window, and retains the recursive-load guard
while the callback runs. A callback may install a window directly; that window
is then used for the remaining content-controller and `windowDidLoad` steps.
Evidence uses the 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the exact extracted AppKit image `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
Tahoe `windowWillLoad` is at `0x7ff806f62754` and is a no-op base hook;
`_windowWillLoad` at `0x7ff806f62676` is the internal path that prepares
top-level objects and dispatches the public hook. `loadWindow` at
`0x7ff806f6276b` checks the loading flag and performs the later nib work. These
static findings support lifecycle ordering only; the local fallback still
does not load nibs or storyboards. The fixture checks once-only callback order
and recursive access while the window remains unloaded; it has not been run
with a complete SDK.

Presentation and OS integration remain incomplete: clip-view animation and
document-change tracking; progress rendering/animation; path URL hierarchy and
file-browser interaction; tab chrome/transition animation; WindowServer cursor
resources; nib/storyboard and document lifecycle; popover windows/animation;
stepper tracking and cell delegation; level-indicator rendering/hit-testing;
and status-bar button rendering/menu tracking. No guest was booted, and no
static import/export result is runtime compatibility evidence.

The Tahoe extracted image UUID is `54773882-E518-35C0-83BE-78779C3D0940`.
The surveyed pearOS stage image UUID is `4C4C4445-5555-3144-A160-098B690D322D`;
its contents and UUID can change when that sibling project is rebuilt.

### Ten layout, panel, and navigation slices

The exact linked artifact
`AppKit/build/abi-pass-next-ten-b/AppKit.framework/Versions/C/AppKit` has
SHA-256 `66a06818cf6c637cfeb9d9afc4b703f9ac5cee527abd3a698fae7b06f91df13b`.
`ipsw class-dump` against the Tahoe cache and that repository binary matched
every Tahoe-declared ivar name and offset: `NSAnimation` 15, `NSColorPanel` 41,
`NSFontPanel` 52, `NSGridView` 10, `NSStackView` 11, `NSRulerView` 19,
`NSPageLayout` 4, `NSPrintOperation` 0, `NSCollectionView` 37, and
`NSPageController` 17. `NSCollectionView` uses a four-byte local padding field
to occupy the gap between this repository's shorter `NSView` extent and the
first Tahoe subclass ivar; all 37 Tahoe fields still land at their measured
offsets.

Schema-9 method encodings match 218/235 selected local class entries:
`NSAnimation` 15/15, `NSCollectionView` 24/25, `NSColorPanel` 20/21,
`NSFontPanel` 8/9, `NSGridView` 29/31, `NSPageController` 35/35,
`NSPageLayout` 13/16, `NSPrintOperation` 26/26, `NSRulerView` 25/25, and
`NSStackView` 23/26. Remaining differences include generated destructors,
local grid helper selectors, the two `NSEdgeInsets` type-tag spellings, and
two page-layout sheet declarations. They are not claimed as complete selector
or ABI parity. The first-window comparison remains 101/101; the Finder name
audit against this binary is 71 direct, 8 reexported, and 0 missing.

The code provides grid row/column/cell bookkeeping; stack arranged-subview and
configuration state; ruler measurements, marker and accessory state; clamped
animation progress/curve state; shared color/font panel state; page-layout
accessory and print-info state; print-operation configuration; collection
section counts and bounded selection; and page-controller object navigation.
Rizin inspection of Tahoe `NSGridView -addRowWithViews:` at `0x7ff8077d4a17`
shows a short branch to the unavailable implementation stub, not a functional
grid layout. Tahoe `NSCollectionView -reloadData` at `0x7ff806f886c7` proceeds
into debug/refresh work absent locally; Tahoe `NSStackView -setOrientation:`
at `0x7ff806f86b51` updates orientation and invalidates layout. The local
stack slice stores orientation but does not implement Auto Layout constraints.
`NSPageLayout -runModalUsingPrintInfo:` at `0x7ff80799c0f8` delegates to modal
presentation and returns a boolean result; local modal calls do not present UI.

Layout/drawing and merged grid cells, stack constraint solving, ruler ticks and
unit conversion, animation scheduling/delegate delivery, native color/font
picker UI, page-layout sheets, print pagination/rendering/delivery, collection
view reuse/virtualization, and page-controller transitions/gestures are
incomplete. All ten fixtures cross-link. They were not guest-run; no VM was
booted, and this static evidence is not desktop or runtime compatibility.

The reproducible export-trie survey below follows `LC_REEXPORT_DYLIB`
recursively, keeping image provenance and renamed explicit reexports. It
visited 29 Tahoe images and one pearOS image. Tahoe AppKit itself has 8,749
direct and 22 explicit reexport entries. Across the closure, the union is
50,578 declared names; the pearOS image declares 1,095 names, with 639
shared and 49,939 reference names absent from its surveyed namespace.
This broad union includes Foundation and other framework APIs, not just
first-window AppKit APIs. A shared name does not demonstrate compatible
signature or behavior. Explicit reexports whose target is not a whole-image
reexport are counted as declarations, not verified resolutions. The survey
does not evaluate availability, symbol flags, dyld load order, or runtime
binding and therefore is not a parity or implementation percentage.

```sh
./AppKit/scripts/compare-exports.sh \
  temp/dyld-local/dyld_shared_cache_x86_64h temp/extracted/AppKit \
  "$PEAROS_ROOT/build/darwin/stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit" \
  "$PEAROS_ROOT/build/darwin/stage" temp/export-survey
jq '{reference_observed_names,target_observed_names,common_names,
  missing:(.missing_names|length)}' temp/export-survey/comparison.json
```

Use a fresh output directory under `temp/`: it contains extracted Apple
images and dumps. The script requires the locally built `dsc_extract` and
`llvm-objdump`; a missing reexport or unrecognized dump format is an error.
The current script also emits `reference.provenance.tsv` and
`target.provenance.tsv`, recording the exact artifact path and SHA-256 for
every image included in each export closure.

### Explicit reexports and existing smoke fixture

For this Tahoe build, AppKit's 22 explicit reexports all name CoreText.
All 22 corresponding names occur as **direct export-trie entries** in the
extracted CoreText image (UUID `3BE7E4F6-73AB-3849-A9C3-F6625386F597`).
This verifies the declared targets exist statically; it does not execute
dyld or establish flags, compatibility versions, or complete resolution
of explicit reexports in the other 28 images.

The sibling's prebuilt `appkit-smoke` (UUID
`4C4C4481-5555-3144-A1B8-1FD479FA7B3E`) has 12 distinct chained imports
attributed to AppKit; all 12 are direct exports of the surveyed staged
pearOS AppKit. This fixture was linked against `Versions/A`, not Tahoe's
`Versions/C`; it exercises additional frameworks and TextKit. The check
does not cover selector dispatch, non-AppKit imports, compatibility version
checks, or whether a window appears.

```sh
./AppKit/scripts/check-fixture-imports.sh \
  temp/extracted/AppKit temp/extracted/CoreText \
  "$PEAROS_ROOT/build/darwin/stage/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit" \
  "$PEAROS_ROOT/build/darwin/appkit-smoke" temp/fixture-survey
jq '{reexports:(.explicit_reexports_resolved_to_coretext_direct|length),
  unresolved:(.explicit_reexports_unresolved|length),
  fixture_present:(.fixture_appkit_imports_present|length),
  fixture_missing:.fixture_appkit_imports_missing}' temp/fixture-survey/result.json
```

This check expects LLVM's chained-fixups dump and the fixture's `AppKit`
ordinal label; it fails rather than claiming coverage for a non-chained
fixture. Keep output under `temp/`.

### Selected Objective-C declarations

The checked-in `AppKit/first-window-selectors.json` manually selects nine
messages from the sibling smoke fixture's application/view/window path;
it is **not** an exhaustive extraction of the fixture's selectors. The
comparison decodes the Tahoe and staged pearOS class and category metadata
with `ipsw class-dump`, then compares decoded return and parameter type lists.
All nine have at least one matching declaration in this build. This includes
`-[NSApplication run]`, which is supplied by the pearOS `OpenRun` category,
not the class's own method list. A class-only dump would misleadingly report
it missing.

```sh
./AppKit/scripts/compare-fixture-signatures.sh \
  temp/dyld-local/dyld_shared_cache_x86_64h \
  /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
  "$PEAROS_ROOT/build/darwin/stage/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit" \
  temp/signature-survey
jq -c '.[] | {class,selector,status}' temp/signature-survey/results.json
```

Declarations are matched as text after decoding; this is not a raw type
encoding, calling-convention, inheritance, or runtime dispatch test. More
than one category declaration may match: load order and the implementation
ultimately selected are not assessed. A missing declaration means it was not
found in the scanned class/category dumps, not necessarily that it is absent
from inherited or dynamically supplied methods. The fixture also calls
TextKit, timer, graphics and other methods outside this nine-selector slice.
The inputs and generated dumps stay local; use a fresh directory under `temp/`.

### Raw first-window method encodings

`AppKit/first-window-raw-selectors.json` covers view hierarchy, coordinate
conversion, drawing, the key and pointer event path, window frame movement,
screen conversion, application loop state, window lifecycle, the initial
color slice, and selected screen, panel, and controller methods with **101
manually selected messages**.
The Tahoe side uses the cache inventory; the target side reads class,
metaclass, and category method lists directly from the local Mach-O. The
scanner handles absolute and small relative Objective-C method entries,
including relative selector references. Tahoe reference and target encodings
are compared byte-for-byte. The
prior sibling baseline matched 67 of 77 entries. It does not expose
`NSApplication finishLaunching`,
`NSView convertRect:toView:`, `convertRect:fromView:`,
`NSWindow convertPointToScreen:`, `convertPointFromScreen:`,
`convertRectToScreen:`, `convertRectFromScreen:`, `display`, `sendEvent:`, or
`NSColor contentBackgroundColor` in the scanned class/category method lists.
These are explicit failures, not assumed matches. `ipsw class-dump` independently
confirms the Tahoe `NSView` hierarchy and drawing declarations, including
`addSubview:`, `removeFromSuperview`, `drawRect:`, and both rect conversions.
For the frame-invalidation change, the evidence source is the local Tahoe
25G229 x86-64h cache at `temp/dyld-local/dyld_shared_cache_x86_64h`;
`ipsw class-dump` locates `-[NSView setFrame:]` at `0x7ff806e09d1a`.
The exact extracted reference artifact `temp/extracted/AppKit` has SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`.
`rizin` disassembly at that address shows frame validation, equality checks,
flag updates, and subsequent geometry handling. That reference behavior
supports invalidating on changed geometry; it does not prove runtime behavior
of this repository build. The repository implementation redraws synchronously
through `setNeedsDisplay:YES` and repaints the whole tree.
The staged sibling framework matched 67 of 77 selected encodings.
Its ten misses are `NSApplication finishLaunching`, both `NSView` rect
conversions, `NSColor contentBackgroundColor`, four `NSWindow` screen
conversions, `NSWindow display`, and `sendEvent:`. This stage predates this
pass's code. The current repository-built framework matches all 101 selected
encodings. The expanded Finder import audit records 28 direct exports, eight
reexports, and 43 missing names. The source and fixtures cross-build and link with the
PureDarwin-compatible macOS SDK; no guest runtime check was run. In the Tahoe
schema 9 inventory,
`-[NSView window]` has raw encoding `@16@0:8`; the focused `ipsw class-dump`
also shows it as a readonly `NSWindow *` property. The source now computes
window ownership through the root responder, and the fixture syntax-checks
assertions for nested views and transfer between two windows.

```sh
./AppKit/scripts/compare-raw-methods.sh \
  temp/dyld-local/dyld_shared_cache_x86_64h temp/extracted/AppKit \
  "$PEAROS_ROOT/build/darwin/stage/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit" \
  temp/raw-method-survey
jq -c '.methods[] | {class,selector,status,target_sources}' \
  temp/raw-method-survey/comparison.json
```

`raw-methods` is intentionally restricted to thin, zero-base x86-64 Mach-O
with `DYLD_CHAINED_PTR_64` rebases and absolute method lists. It rejects
unsupported pointer formats and relative lists rather than guessing. Nine
category owner pointers are external binds and are reported unresolved; no
methods from them are claimed. The scanner preserves multiple candidate
encodings and origins but does not simulate category load order, inherited
methods, forwarding, Objective-C dispatch or actual calling conventions.
The selected messages do not cover the fixture's TextKit, Foundation,
QuartzCore, timer, or all dynamically checked font selectors. A raw match
is static evidence, not proof that the guest ISO contains the same staged
binary or that this repository's framework implements it.

Remaining: resolve other images' explicit reexport targets and verify flags
and versions; extend the fixture API inventory beyond these 14 selectors;
compare the remaining raw method encodings, ivar layout and dynamic behavior; and test
the chosen install name and compatibility versions in a guest. The existing
pearOS `src/display/appkit_smoke.m` exercises drawing and key events, but
it uses the sibling's existing implementation, not this repository's
framework. Reusing it as a baseline must not mark our framework-load or
first-window gates complete.

### Export-trie based desktop import audit

`audit-desktop-imports.sh` now reads `llvm-objdump --macho --exports-trie`
instead of treating every global symbol-table entry as an exported name. With
the exact target binary
`AppKit/build/abi-pass-next-ten-b/AppKit.framework/Versions/C/AppKit`
(SHA-256
`66a06818cf6c637cfeb9d9afc4b703f9ac5cee527abd3a698fae7b06f91df13b`), the
refreshed audit reports 71 Finder imports exported directly and eight found
through the inspected UIFoundation reexport; none of the 79 AppKit-name
overlaps is missing. Dock has no matching AppKit names. The audit emits a
separate `.provenance.tsv` with exact reference and target binary paths and
SHA-256 values. The result is static name evidence only: it does not attribute
each undefined name to the AppKit ordinal or prove runtime binding, selector
dispatch, compatibility-version acceptance, or desktop behavior.

Tahoe metadata was independently inspected with `ipsw class-dump` against the
local `dyld_shared_cache_x86_64h`; `NSWindow -close` is present at
`0x7ff8070afc4f`. Rizin inspection of Tahoe `NSGridView -addRowWithViews:` at
`0x7ff8077d4a17` shows the short unavailable-stub tail (`jmp rax`), not usable
grid-layout behavior. Both are reference-only observations and do not alter
the target binary's runtime status.

### Previous repository artifact (2026-12-30)

The fresh PureDarwin cross-build is
`AppKit/build/abi-pass-active/AppKit.framework/Versions/C/AppKit`, SHA-256
`c2224244b0b6cfa730def41fc2b29f0e0e4c80dd0d362cd9d37e8d98802f842b`.
`llvm-objdump` confirms the Tahoe install name, compatibility version
`45.0.0`, and current version `2685.70.102`. The exact binary has 102/102
selected raw Objective-C encodings matching the Tahoe cache inventory, with
zero mismatches and zero unresolved category owners in
`temp/abi-pass-active-raw/comparison.json`.

The desktop import report for this same target is
`temp/abi-pass-active-desktop.tsv`; its adjacent provenance file records the
exact staged reference and target paths and SHA-256 values. Finder has 71
direct exports and eight names reached through the inspected UIFoundation
reexport among 79 overlapping names; Dock has no overlap. Matching export
names are static evidence and do not prove dyld binding or desktop behavior.
The link used cached Tahoe 26.7 UIFoundation as an input for a macOS 26.5
target, so the build emitted a version warning. It is not evidence of a
target-compatible open UIFoundation implementation.

This build adds `NSWindow orderOut:` using the existing visibility transition,
and redraw invalidation for changed view frames and hierarchy mutations.
`NSButton` now paints its title with CoreText and its image with the current
graphics context, and its title, image, state, and border setters request a
redraw. It does not yet implement Tahoe's button styles, alternate content,
image placement options, keyboard equivalents, or pressed-state tracking.
The fixture and full framework cross-linked, but no guest was booted; the
bitmap presentation and interactive behavior remain unverified.

### NSButton alternate content and image position

The local Tahoe 25G229 cache dump reports `alternateTitle` and
`alternateImage` as object properties and `imagePosition` as an unsigned
integer property. Its class layout already contains the required tail, so the
repository stores these values as associated objects and adds no ivars.
`ipsw class-dump` places `-[NSButton alternateTitle]` at `0x7ff807134f7b`
and `-[NSButton imagePosition]` at `0x7ff80704a730`; Rizin shows both getters
forward through `NSControl`'s `_cell`. This pass provides a local state model:
the selected state chooses alternate title/image, and left/right/leading/
trailing/no-image/image-only modes affect drawing. Vertical and overlapping
image positions remain a TODO. The selector fixture now includes the six
getters/setters, but the current modified tree still needs a completed build
and exact-binary comparison before these signatures can be reported as
verified.

### Menu keyboard-equivalent dispatch

The local Tahoe cache declares `-[NSMenu performKeyEquivalent:]` at
`0x7ff807090003`, `-[NSMenuItem keyEquivalentModifierMask]` at
`0x7ff806dbef1c`, and its setter at `0x7ff806dbee3c`. Rizin shows
`NSMenu performKeyEquivalent:` checking event type 10 (key down) before key
matching, and `NSMenuItem` initializes its compact modifier byte to `0x10`
(Command). The public modifier mask maps onto the byte's modifier bits without
adding ivars.

`NSMenu performKeyEquivalent:` now accepts a key-down event when it exposes
`charactersIgnoringModifiers` and `modifierFlags`, requires the exact item
modifier mask, and dispatches only enabled items with a direct target/action.
The existing string-input compatibility path remains available for the local
fixture. The current pearOS event payload supplies key code and flags but no
characters, so it cannot drive menu equivalents until keyboard-layout text
translation is provided. Delegate validation, responder-chain target lookup,
localized shortcuts, and system menu matching remain absent.

### NSView bounds and visibility follow-up

The Tahoe reference is the local 25G229 x86-64h cache at
`temp/dyld-local/dyld_shared_cache_x86_64h`; its extracted AppKit artifact
`temp/extracted/AppKit` has SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`.
`ipsw class-dump` locates `-[NSView setBounds:]` at `0x7ff806e9b5d8` and
`-[NSView setHidden:]` at `0x7ff806dec402`. Rizin shows bounds validation and
dirty-state/geometry work in `setBounds:`; `setHidden:` forwards to an internal
helper with display invalidation enabled. The cache schema-9 encodings are
recorded directly in the first-window inventory.

The repository slice now implements `setBounds:`, `setBoundsOrigin:`, and
`setBoundsSize:` with finite/nonnegative geometry checks and redraw on change.
Hidden state and autoresizing-mask storage use associated objects, preserving
the Tahoe ivar tail. Hit testing and view-tree rendering skip hidden views and
hidden ancestors. Automatic resizing from the mask remains TODO; no layout,
tracking-area, or Tahoe `_vFlags` behavior is claimed. The fixture is in the
full cross-build but has not been guest-run.

### NSTextField drawing slice

The reference cache is Tahoe 25G229 x86-64h. `ipsw class-dump` locates
`-[NSTextField setDrawsBackground:]` at `0x7ff806e04827`; Rizin shows this
entry forwarding to the inherited `NSControl` cell. This is static reference
evidence only. The target preserves `NSTextField`'s existing declared ivars
and keeps the added visible state out of line.

`NSTextField drawRect:` paints its configured/default background and border,
then a CoreText line from `stringValue` or `placeholderString`, with horizontal
alignment, color selection, and bounds clipping. Changes to displayed
properties and value setters request a redraw. Multiline wrapping, truncation,
editing, selection, marked text, and live rendering are still absent. The
implementation and fixture pass PureDarwin syntax compilation with
`-Wall -Wextra -Werror`; no guest was run.

### NSButton pointer tracking

Tahoe's `NSButton` class dump does not list a local `mouseDown:` override;
the inherited `NSControl -mouseDown:` is at `0x7ff807516eb9`. Rizin shows
that reference entering control tracking based on the event and forwarding
through its auxiliary/cell path. The repository button overrides inherited
down, drag, and up dispatch because the window already captures the original
mouse-down view and later routes matching drag/up events to it.

Associated state tracks whether a press is active and whether the current
pointer remains inside bounds. Leaving cancels the visual press, re-entering
restores it, and release invokes target/action only when enabled and inside.
The control fixture uses private synthetic NSEvent initializers to exercise
cancel, re-entry, and disabled sequences. It syntax-compiles with the
PureDarwin SDK; no live pointer sequence or window capture has been guest-run.

### File-backed NSImage representation

Tahoe's local cache dump confirms `initWithContentsOfFile:` at
`0x7ff807024d95`, `initWithContentsOfURL:` at `0x7ff806f9f495`, and
`initWithCGImage:size:` at `0x7ff806ee7bcb`, and
`drawInRect:fromRect:operation:fraction:` at `0x7ff806f0d458`. Rizin shows the
draw method as a short dispatch tail, not a readable body. Rizin on the exact Tahoe
`temp/extracted/AppKit` artifact (`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`)
shows the file initializer forwarding to a URL/source path. PureDarwin's staged
ImageIO API is implemented through CoreGraphics `CGImageSource` symbols.

The repository now accepts local file URLs, reads raster dimensions before
decoding, rejects empty images, dimensions above 16,384, and rasters above 64M
pixels, then retains the decoded `CGImage` in the existing `_reps` slot. This
preserves NSImage's Tahoe ivar layout. Direct CGImage construction and drawing
are supported too. Source rectangles are clipped to the image's logical bounds,
mapped to top-down raster pixels, and proportionally clipped in the destination.
All thirteen AppKit compositing operations map explicitly to CoreGraphics blend
modes; invalid operation values are ignored. The fixture references cropped
and full-image draws. Only the first image frame is loaded; vector/EPS,
animation, and live visual orientation have not been validated. No guest-render
test was run.

### Previous exact repository artifact (2026-12-30)

The latest full PureDarwin cross-build is
`AppKit/build/abi-pass-next-window-final/AppKit.framework/Versions/C/AppKit`,
SHA-256 `133bb90f33cc067cc838ef92aa457fc25588b8c053e9d162efd0e75797a39c69`.
The raw-method comparison against the local Tahoe 25G229 x86-64h cache has
178/178 matching selected encodings, zero mismatches, and zero unresolved
category owners in `temp/abi-pass-next-window-final-raw/comparison.json`.
The expanded inventory covers 19 classes. This is selector/type evidence for
the exact built artifact, not runtime compatibility.

The matching desktop import audit is
`temp/abi-pass-next-window-final-desktop.tsv`; its provenance sidecar identifies
the exact target and staged reference hashes. Finder has 71 direct exports and
eight names through the inspected UIFoundation reexport among 79 overlapping
names, with zero missing; Dock has no overlap. The link used cached Tahoe 26.7
UIFoundation against the 26.5 target SDK, so the build emitted a version
warning. This does not establish compatibility with a target-version
UIFoundation implementation.

The full framework and AppKit ABI fixture cross-linked, and the host window
suite passed. No VM was booted and no fixture was guest-run. Consequently this
pass verifies static encodings, export-name classification, and host-side
window/event kernels; it does not verify dyld binding, visible desktop
presentation, or interactive behavior. Remaining implementation gaps include
keyboard-layout translation for menu equivalents, text editing and multiline
layout, button styles and vertical image placement, automatic autoresizing,
scroll gestures/momentum, live WindowServer resize, display scheduling, and
desktop runtime acceptance.

### Previous exact class-layout audit (superseded 2026-12-30)

`tools/appkit-abi` now reads local x86-64 Objective-C class RO records and
reports class instance extents plus each declared ivar's name, offset, size,
and type encoding alongside the selected method comparison. The exact target
for this audit is
`AppKit/build/abi-pass-active-nswindow-layout/AppKit.framework/Versions/C/AppKit`,
SHA-256 `9a2db30e2b83417f64f2c6de34bd408249bd7eee673825ae69702d5a258cd6c9`.
Its comparison in `temp/abi-pass-nswindow-layout-comparison.json` reports
180/180 selected method encodings, 8/19 full class-layout matches, and 16/19
classes with matching memory layout (instance size, ivar names, offsets, and
sizes). No target superclass binds remain unresolved. The `NSWindow` 54-ivar layout and inherited `NSPanel` extent now match
the Tahoe cache exactly. `NSView` and `NSScrollView` still have memory-layout
mismatches; other classes with matching memory layout have some differing
ivar type encodings. This is static evidence for the named artifact, not a
claim that the layout gaps are resolved in the current source tree.

The full unique-signature comparison for that same target in
`temp/abi-pass-nswindow-layout-inventory-comparison.json` finds 313 exact
method signatures and 29 local-only signatures. Of the reference-only
signatures, 8,260 are attributed to Tahoe AppKit, 3,576 to other image paths,
14 to both AppKit and external images, and 325 have unknown source provenance.
These categories keep reexported/external declarations separate from methods
absent in the local AppKit image. The original seven-class first-window slice
has the following local coverage in this artifact:

| Class | Local unique | Tahoe unique | Exact | Local only | Tahoe AppKit only |
|---|---:|---:|---:|---:|---:|
| NSApplication | 10 | 948 | 9 | 1 | 794 |
| NSResponder | 22 | 486 | 20 | 2 | 449 |
| NSWindow | 26 | 2,498 | 23 | 3 | 2,182 |
| NSView | 34 | 2,478 | 30 | 4 | 1,392 |
| NSEvent | 14 | 306 | 10 | 4 | 185 |
| NSGraphicsContext | 4 | 46 | 3 | 1 | 39 |
| NSColor | 26 | 890 | 26 | 0 | 266 |

The method inventory deduplicates exact `(side, selector, type encoding)`
signatures and preserves class/category ownership and reference image paths.
It does not treat external-only signatures as implementations in this AppKit
image or as verified desktop runtime bindings.

### Current ABI and desktop snapshot (2026-12-30)

The current cross-built framework is
`AppKit/build/abi-pass-post-df2c5fe-final/AppKit.framework/Versions/C/AppKit`,
SHA-256 `44c5d00ac8aa98bdb99b1802d3c3d7b87d51f5275d292047d36ebb6d4c4973f5`.
It was built from the current repository sources with the PureDarwin 26.5 SDK
and cached Tahoe 26.7 UIFoundation reexport input. The linker warns that the
reexport is newer than the target minimum; the build completes and cross-links
all fixtures. No guest runtime claim is made.

The exact Tahoe comparison was regenerated from
`temp/dyld-local/dyld_shared_cache_x86_64h` and
`temp/extracted/AppKit` into
`temp/abi-pass-post-df2c5fe-final-raw/`. All 253 selected method encodings
match. Of 19 compared classes, 16 match instance size, superclass, ivar names,
offsets, sizes, alignments, and type encodings; all 19 match memory layout.
The all-method inventory at
`temp/abi-pass-post-df2c5fe-final-inventory.json` records 410 exact unique
signatures and 44 target-only signatures; Tahoe has 8,176 AppKit-only, 3,575
external-only, 12 mixed-provenance, and 315 unknown-provenance reference-only
signatures.

The desktop import classification was refreshed against this same binary at
`temp/abi-pass-post-df2c5fe-final-desktop.tsv`; its provenance sidecar binds
the target SHA above. Finder has 79 names overlapping staged AppKit exports:
71 direct, 8 through the inspected UIFoundation reexport, and 0 absent from the
repository framework closure. Dock has no direct-name overlap. These
export-name results do not prove runtime symbol binding or desktop behavior.

### Modal application loop slice (2026-12-30)

Static modal API evidence came from
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the matching extracted Tahoe `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` identifies `modalWindow`, `runModalForWindow:`,
`stopModal`, `stopModalWithCode:`, and `abortModal`; Rizin disassembly was
inspected at `0x7ff80704b57a`, `0x7ff8071449c6`, `0x7ff8070ada8c`, and
`0x7ff80763d71b`. `stopModal` forwards Tahoe's `-1000` stopped response;
`abortModal` sets its distinct aborted response.
Nonblocking modal sessions now have begin, one-step pump, and end paths. The
session token uses Tahoe's observed 21-field opaque structure layout; Rizin
inspection covered `beginModalSessionForWindow:` at `0x7ff80704bfe4`,
`runModalSession:` at `0x7ff80763d933`, and `endModalSession:` at
`0x7ff80709c80b`. The event fixture includes continue, stop, and abort cases.
The repository now has a nested modal state stack, response/abort completion,
event routing to the active modal window, and key-window restoration. This is
repository implementation evidence only; modal ordering and rejection have
not been compared under a guest runtime.

Nested session handling now requires distinct windows, lets only the top
session pump events, and accepts end only for the active top session. Ending a
child restores its parent modal as key; ending the parent restores the prior
key window. The fixture queues an event for the outer session while an inner
session is active, checks that the event stays queued, rejects a duplicate
window session, and then verifies both cleanup steps. Tahoe's
`runModalSession:` at `0x7ff80763d933` enters `__NSTryRunModal` before the modal
run bridge; Rizin shows a main-thread gate and the nested-run handoff. Tahoe's
`endModalSession:` at `0x7ff80709c80b` checks session state before routing to
cleanup helpers. These static control-flow observations do not confirm the
repository's duplicate-window policy or exact nested-session responses.
The expanded fixture is not built in the incomplete SDK stage.

### Parent-sheet teardown

`NSWindow.close` now ends attached sheets with the stopped response before
tearing down the parent. Closing a sheet clears its parent's attachment and
calls its completion once. A closing parent rejects new sheet attachments.
NSApplication routes key events to the active sheet and blocks pointer events
targeted at the covered parent while that sheet is key. The application event
fixture includes both routes.
Tahoe reference evidence is from the same cache and extracted AppKit
hashes above: `ipsw class-dump` confirms the sheet API, and Rizin inspected
`beginSheet:completionHandler:` at `0x7ff807094ad6` and
`endSheet:returnCode:` at `0x7ff80709c6f8`. The WindowServer-free fixture has
parent-close and reattachment-rejection cases; it awaits a complete SDK build.
`NSWindow.close` itself is present at `0x7ff8070afc4f` in the same extracted
artifact; Tahoe forwards it into its close implementation.

For the active-sheet routing audit, `ipsw class-dump` printed
`NSApplication sendEvent:` at `0x7ff806d9c052`, but `ipsw dyld a2s` resolves
that address to `-[NSApplication setDelegate:]`, and Rizin disassembles the
same address as that setter. The address association is therefore rejected as
unreliable and is not used as behavioral evidence. `ipsw` independently
identifies `-[NSWindow isSheet]` at `0x7ff806defca9`; Rizin confirms it reads
the sheet bit from `_styleMask`. This supports the sheet predicate only, not
the event-routing behavior, which remains fixture-source evidence pending a
valid build.

### Tracking-rectangle event path

NSView now stores ABI-sized tracking rectangle tags with owner, bounds, and
inside state. NSWindow updates the view tree before mouse dispatch, and NSEvent
can carry Tahoe tracking numbers and user data for enter/exit callbacks. Static
evidence is from the same hashed cache and extracted Tahoe AppKit artifact
above. Rizin inspected NSView add/remove at `0x7ff8077b1f13` and
`0x7ff8077b1fcd`, and NSEvent's enter/exit factory at `0x7ff806f62247`.
Transitions are based on the next in-window pointer event; a pointer leaving a
window with no later event still needs a server-side exit notification. The
fixture is source evidence until a complete SDK build runs it.

The selector manifest now includes the new sheet, modal-session, box drawing,
path-control drag, tracking, title-font, named-image, window-toolbar,
menu-supermenu, accessibility-element geometry, and toolbar overflow APIs.
It also includes the `NSPathControlItem` image type, scroll-view scroller
visibility accessors, and the window-controller `windowWillLoad` hook. Static
types for these added entries come from the same schema 9 inventory; no exact
current repository binary comparison is available.
Their signatures were checked against
the cached schema at
`temp/abi-pass-post-df2c5fe-final-raw/tahoe/appkit-schema9.jsonl`, which is
bound to the same Tahoe cache and extracted AppKit hashes above. This checks
the reference-side encodings only; the new repository binary has not yet been
built for an exact raw comparison.
All explicit `types` values in the current selector manifest were checked
against the cached schema9 inventory at that path; this validates each
reference-side declaration and does not compare the unbuilt repository source.

### Current exact-binary refresh (2026-12-30)

The current source tree was cross-built with the local PureDarwin SDK overlay
into `AppKit/build/abi-pass-keyview/AppKit.framework/Versions/C/AppKit`.
That exact x86-64 Mach-O target artifact has SHA-256
`6fce0f6b199fabfc2d6096fe8ffe4b46d653f829a45e26c18e1a71ddf36d1a2b`.
The build links cached Tahoe UIFoundation
`temp/extracted/UIFoundation` (SHA-256
`fd038942b4278c90f034f5344e5629d1c1dbe8870b2f979b98dd2e95a2f44ae0`) and
emits the Tahoe 26.7 versus 26.5 minimum-version warning. Duplicate
UIFoundation loads were removed and the reexport check passed. The full
framework and all registered fixture targets cross-linked; fixtures were not
executed.

The reference is macOS 26.7 build 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`), with
extracted AppKit `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). The
fresh raw comparison at
`temp/abi-pass-continued-final-2/raw/comparison.json` matches all 353 selected
method encodings. All 28 pinned class memory layouts match; 26 also match ivar
type encodings. `NSScreen` retains an opaque state type and `NSScrollView` has
reserved flag-name differences. This inventory is a selected first-window
scope; new NSAnimation, NSScroller, NSRulerMarker, NSColorList, NSGridView, and
NSStackView slices have separate class-local evidence and are not included in
these 28 layout rows. This is static metadata evidence, not runtime
compatibility.

The desktop import classification for this same target is
`temp/abi-pass-continued-final-2/desktop.tsv`; its provenance sidecar binds the
target SHA above and the staged AppKit SHA. Finder has 79 AppKit-name overlaps:
71 direct exports, eight through the inspected UIFoundation reexport, and no
absent names. Dock has no matching names. These export-name results do not
prove dyld binding or desktop behavior. No guest was booted; framework loading
and first-window presentation remain unverified.

### NSBox title rendering

NSBox title widths now come from CoreText line metrics instead of a fixed
characters-times-seven estimate. `drawRect:` draws the title clipped to
`titleRect`, using the optional font's PostScript name and point size when
available; title state remains out of line so Tahoe's inherited ivar layout is
unchanged. The focused fixture checks that a longer heading
gets a wider measured title gap, custom font name and size, and left/center/
right alignment through the lazy title cell. Tahoe evidence: the cache and
extracted AppKit hashes above; `ipsw class-dump` reports the `titleFont`,
`titleRect`, `titleCell`, and `setTitle:` surface. Rizin disassembly of
`setTitle:` at `0x7ff807e4d7e8` shows the title-cell update path; `titleCell`
at `0x7ff807e4d987` loads the reference ivar at offset `0x268`. The local cell
is stored out of line. These are static shape and implementation references;
the focused fixture has not run against a complete SDK or guest. Tahoe's
`titleCell` at `0x7ff807e4d987` loads `_titleCell` from `self+0x268`; the local
cell remains out of line. That reference supports the selector and storage
shape, not visual equivalence. Visual-provider delegation now selects separate
standard, separator, old-style, and custom provider classes. Tahoe-specific
visual equivalence remains open.

### Current ten-slice follow-up (2026-12-30)

The exact framework artifact is
`AppKit/build/abi-pass-next-ten-c/AppKit.framework/Versions/C/AppKit`, SHA-256
`18e50e9e2cad0b1a2f8159c5068b0e1bf15f49f0b9f0c5fadb10be08478569be`.
The PureDarwin 26.5 cross-build completed with warnings only for the cached
Tahoe 26.7 UIFoundation reexport input. Every registered fixture cross-linked,
including the new drag-image-component fixture. No fixture was executed in a
guest, and no VM was booted.

Against this exact binary, the pinned first-window comparison is still 353/353
selected raw method encodings in
`temp/abi-pass-next-ten-c-final-3/comparison.json`. Tahoe's 25G229
x86-64h reference is `temp/dyld-local/dyld_shared_cache_x86_64h`; Rizin
inspection was against its extracted `temp/extracted/AppKit`. In the class
layout check for `NSApplication`, `NSWindow`, `NSMenu`, `NSAlert`, `NSWorkspace`,
`NSView`, `NSRulerMarker`, `NSDraggingItem`, `NSDraggingImageComponent`, and
`NSStatusBar`, all 10 classes' measured ivar names/offsets matched. `NSScreen`
retains its known opaque `_state` representation (`_state[38]` locally versus
the omitted type/name spelling in ipsw's Tahoe dump); this is not newly claimed
as exact type-encoding parity. A fresh dump of the 28 pinned first-window
classes against this same binary matched ivar names, sizes, and offsets for
27/28; the sole textual mismatch is that opaque `NSScreen` state declaration,
whose measured extent and start offset still match Tahoe.

The behavior additions are launch-finish delegate delivery guarded against
reentrant duplicate delivery; `NSView.ignoresMouseEvents` backed by Tahoe's
existing `ignoreHitTest` flag; scaled NSScreen backing-rectangle conversion;
recursive nested submenu key-equivalent lookup with a depth limit; reentrant
alert-sheet completion cleanup; workspace filesystem-change hooks; cached
dragging image-component provider results; and ruler-marker drag state/location
updates. Rizin evidence includes Tahoe
`NSWorkspace -noteUserDefaultsChanged` at `0x7ff807c9d203`, a no-op that the
local compatibility hook preserves, `NSDraggingItem -imageComponents` at
`0x7ff807f5318c`, whose provider result is cached into `_components`, and
`NSDraggingItem -setDraggingFrame:contents:` at `0x7ff807f5306e`, which creates
a keyed component and supplies its contents and frame. Tahoe
`NSDraggingImageComponent -animationKeyFrameBlock` at `0x7ff807f52cc8` returns
nil; the local implementation matches that behavior. `NSRulerMarker
-trackMouse:adding:` at `0x7ff8079f2ed5` has a substantial event-tracking
implementation; the local marker currently has only a bounded move/up state
slice and does not claim full drag, pin, remove, or ruler integration parity.

The desktop import audit against this exact target is
`temp/finder-desktop-imports-next-ten-c.tsv` with its provenance sidecar.
Finder has 71 direct and 8 reexported names, 0 absent; Dock has 0 overlaps.
This is static export-name evidence only. The host-window test command was
attempted but did not link because its host test target omitted
`ws_cursor_set_shape`, `ws_raw_header`, and `ws_raw_simple`; the cross-build
itself succeeded. Runtime first-window, live desktop, accessibility bridge,
native panels, and full event behavior remain unverified.

### Post-a8908e5 multi-slice follow-up (2026-12-30)

The latest exact framework artifact is
`AppKit/build/abi-pass-post-a8908e5/AppKit.framework/Versions/C/AppKit`, SHA-256
`66dfa5fa206ccd66c1bcf99278b4aa3edc9d4ed52dd86143e9aeaa45b59b5e3e`.
The PureDarwin 26.5 cross-build succeeded, including the new
`pears-nsimageview` fixture, with only the known cached Tahoe 26.7
UIFoundation version-warning diagnostics. `AppKit/build-smoke.sh` passed.

Against this exact binary, the pinned first-window raw comparison remains
353/353 encodings in `temp/abi-pass-post-a8908e5-final/comparison.json`. A
fresh 28-class `ipsw class-dump` layout comparison against the pinned Tahoe
dump matched measured ivar names, sizes, and offsets for 27/28 classes; the
sole textual difference is the previously known opaque `NSScreen` state field
with matching extent/start offset. The desktop import audit is
`temp/finder-desktop-imports-post-a8908e5.tsv` and its provenance sidecar:
Finder has 71 direct and 8 reexported AppKit names with 0 absent, while Dock has
0 overlaps. This remains static export-name evidence, not dyld binding or
runtime behavior.

The host-window target now supplies fake WindowServer cursor/raw-request
symbols and asserts shape/tracking request fields. All 13 host tests pass via
`PEAROS_ROOT=/home/creitin/pearOS-XNU-Edition bash AppKit/scripts/test-window-host.sh`.
No VM was booted and fixtures were not guest-run.

Implementation additions in this pass are: NSToolbar will/did add/remove
notifications and delegate hooks; NSTextField stale selection-anchor cleanup
after forward delete; NSClipView content-inset scroll clamping; NSCursor
`forceSet`; logical NSPopover `isShown`; NSSlider `minValue`/`maxValue`,
`altIncrementValue`, and accessibility increment/decrement; NSSegmentedControl
empty-tag and disabled-segment selection fixes; NSProgressIndicator phase reset
and live stopped-visibility updates; NSPathControl drag/drop URL and filename
handling; NSCollectionView class registration, reuse, and index-path-checked
item creation; NSBox rounded borders and aligned titles; NSImageView finite
geometry validation and frame drawing; NSPrintOperation running/cancelled
state and current-operation restoration; NSOpenPanel delegate URL validation;
NSStepper wrap and accessibility behavior; NSLevelIndicator validation;
NSButton vertical/overlapping image layouts; NSColorWell shared-panel alpha
synchronization; independent NSTableView keyboard selection focus; and
NSColor `darkGrayColor`/`lightGrayColor`. These are partial behavior slices:
Tahoe visual parity, cell delegation, pagination/delivery, native panel
presentation, live animation timing, accessibility bridge, and runtime
first-window acceptance remain unverified.

### Post-ebb0aa7 multi-slice follow-up (2026-12-30)

The latest exact artifact is
`AppKit/build/abi-pass-post-ebb0aa7/AppKit.framework/Versions/C/AppKit`, SHA-256
`f13d083555f3ee4fcd243040364c79ab02705279bcc895d858d332c89e9eaf1b`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the existing cached 26.7 UIFoundation version warnings only.
`AppKit/build-smoke.sh` passed, and all 13 host-window checks passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-post-ebb0aa7-final/comparison.json`. A fresh 28-class layout
dump matched measured fields for 27/28 classes, with only the known opaque
`NSScreen` state spelling differing while its start offset/extent match.
Desktop import classification is in
`temp/finder-desktop-imports-post-ebb0aa7.tsv` and its provenance sidecar:
Finder has 71 direct and 8 reexported AppKit names, 0 absent; Dock has 0
overlaps. These remain static surface results; no VM was booted and fixtures
were not guest-run.

This pass added: NSGridView cell range merging with relayout and covered-view
removal; scale-aware NSRulerView tick spacing and cache invalidation;
NSScroller page stepping by the non-visible knob fraction; NSSplitView divider
hit testing and color filling; NSTabView item replacement with selection repair,
ownership checks, view attachment, and count notifications; NSVisualEffectView
setter normalization, corner-radius clamping, and change-driven redraw;
NSBrowser delegate-backed columns, item lookup, and row selection; NSPasteboard
`addTypes:owner:` with type deduplication and change counts; NSAnimation’s
private progress handler with stop/finish flags and associated block storage;
and NSSearchField immediate-search deduplication. Integration also corrected
NSTabViewItem declaration/import compile issues, NSVisualEffectView sign
checking, and the NSGridCell merged-state header declaration. Remaining gaps
include native tab chrome and animation, browser matrices/rendering, system
pasteboard transport, ruler unit/cycle algorithms, appearance-specific split
dividers, full visual-effect rendering/masks, and live runtime acceptance.

### Post-93eabc5 multi-slice follow-up (2026-12-30)

The latest exact artifact is
`AppKit/build/abi-pass-post-93eabc5/AppKit.framework/Versions/C/AppKit`,
SHA-256
`ae74d0cbf6e9106f6470d9c42f27d6417724c334ac58e7768800ff6802ed6a20`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the existing cached 26.7 UIFoundation version warnings only.
`AppKit/build-smoke.sh` passed and all 13 host-window checks passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-post-93eabc5-final/comparison.json`. A fresh 28-class layout dump
matched measured fields for 27/28 classes; only the known opaque `NSScreen`
state spelling differs while its start offset and extent match. Desktop import
classification in `temp/finder-desktop-imports-post-93eabc5.tsv` and its
provenance sidecar reports Finder 71 direct and 8 reexported names with 0
absent, and Dock 0 overlaps. These are static results: no VM was booted and
fixtures were not guest-run.

This pass added: NSColorSpace lazy ColorSync transform conversion with runtime
symbol resolution and a matching/equal-component CoreGraphics fallback for
hosts without the transform family; NSColorList change notifications on
successful color edits; NSColorPanel alpha hiding/opaque enforcement and mask
normalization; NSFontPanel enabled state, strong selection/accessory ownership,
and NSFontManager conversion bridging; NSPageLayout modal print-info state
handoff; NSTableColumn `isResizable`/`setResizable:` and corrected resizing
mask flag order; NSTableHeaderCell sortable header title space reservation,
bounded indicator geometry, and triangle drawing; NSTableRowView state-driven
redraw invalidation and NSTableCellView objectValue/textField propagation;
NSSplitViewController/NSSplitViewItem child containment, delegate thickness/
priority/sidebar/collapse rules, and collapse permission; and
NSTabViewController tab-view/delegate synchronization with child containment.
Integration also fixed NSFontPanel strong-store compile errors, added the
NSTextFieldCell base `drawingRectForBounds:` declaration/implementation, added
NSTabViewController's NSTabViewDelegate conformance, imported CGColor headers
for color-space tests, and linked the color-space fixture against staged
CoreGraphics. Remaining gaps include native panel presentation and picker UI,
table-driven resize notifications and full cell/header rendering, split-view
overlay/collapse animation geometry, tab transition animation and toolbar-style
UI, full ColorSync cross-space conversion when transforms are absent, and live
desktop/first-window acceptance.

### Post-7bc7937 multi-slice follow-up (2026-12-30)

The latest exact artifact is
`AppKit/build/abi-pass-post-7bc7937/AppKit.framework/Versions/C/AppKit`,
SHA-256
`e44df6a85dc460c453ff4d39a88b5763e327efcc9e8762ea2e3381efda5aa1bd`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the existing cached 26.7 UIFoundation version warnings only.
`AppKit/build-smoke.sh` passed and all 13 host-window checks passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-post-7bc7937-final/comparison.json`. A fresh 28-class layout dump
matched measured fields for 27/28 classes; only the known opaque `NSScreen`
state spelling differs while its start offset and extent match. Desktop import
classification in `temp/finder-desktop-imports-post-7bc7937.tsv` and its
provenance sidecar reports Finder 71 direct and 8 reexported names with 0
absent, and Dock 0 overlaps. These are static results: no VM was booted and
fixtures were not guest-run.

This pass added: NSColor component access, blending, alpha replacement, and
component equality/hash; NSColorWell takeColorFrom/action and style refresh;
balanced NSCursor hide/unhide and hidden-until-move state; NSPopUpButton
selection/removal validation; NSProgressIndicator range clamping and non-finite
input rejection; NSText attributed storage and alignment actions; NSWorkspace
LaunchServices status errors and icon path validation; NSPageController
selection, delegate transitions, history, and identifier updates;
NSStackView hidden-view detachment; NSRulerMarker pinned drag handling;
NSTableView data-source/prepared-cell/delegate selection hooks;
NSMenu insertion-index validation; NSOpenPanel alias resolution and result
filtering; NSSavePanel extension-driven content-type selection; NSPanel style
mask validation; NSScrollView background and border drawing; NSStatusItem width
and relayout checks; NSPrintOperation cancellation and concrete-run guards;
NSBezierPath element/winding/clip methods; NSAlert response reset;
NSSegmentedControl single-selection repair; NSViewController viewDidLoad
delivery; NSPathControl URL component chains and selection retention;
NSWindowController frame-autosave forwarding; NSLevelIndicator tick-mark model;
NSSlider range/alternate stepping; NSBox content-view margins/ownership;
NSToolbar delegate-ordered selectable items; oversized NSStepper wrap;
NSScreen deviceDescription; and NSControl sendAction target/outcome checks.
Integration kept NSScrollView's measured layout intact by moving new background
state to associated objects, registered the new NSTableView fixture in
`build-responder.sh`, and fixed several fixture header/API compile mismatches.

Remaining gaps include native rendering for colors, panels, alerts, toolbars,
and table/collection views; NSWindow frame-autosave persistence; full
NSViewController nib/appearance lifecycle; page-controller snapshots and
gestures; split-view/tab transition animations; and live desktop/first-window
acceptance.

### Post-dc16bf6 batch (2026-12-30)

The latest exact artifact is
`AppKit/build/abi-pass-current-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`5ed2d9dd8705f89db6e44bd9f5b10c242fb1f07adc1e934e5c5134cdbc2e53c9`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the existing cached 26.7 UIFoundation version warnings only.
`AppKit/build-smoke.sh` passed and all 13 host-window checks passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-post-dc16bf6-raw/comparison.json`. A fresh 28-class layout dump
matched all 28 memory layouts; 26 classes also match ivar type encodings, with
the known opaque `NSScreen` state and reserved `NSScrollView` flag names as
type-only differences. The declared export comparison in
`temp/abi-pass-post-dc16bf6-export2/comparison.json` keeps the reference
namespace as static evidence only. Desktop import classification in
`temp/abi-pass-post-dc16bf6-desktop.tsv` and its provenance sidecar reports
Finder 71 direct and 8 reexported names with 0 absent, and Dock 0 overlaps.
These are static results: no VM was booted and fixtures were not guest-run.

This pass added: NSResponder weak reverse-chain bookkeeping; NSView key-view
chain traversal, `NSPointerArray` reverse links, and the `intrinsicContentSize`
/`invalidateIntrinsicContentSize` entry points; NSCell layout-direction state
plus `userInterfaceLayoutDirection`; NSTableHeaderCell `_useRTL` and
Tahoe-backed RTL indicator placement; NSOpenPanel legacy
`beginForDirectory:file:types:modelessDelegate:didEndSelector:contextInfo:`
with a cycle-free completion bridge; NSColorPanel typed accessory-view
ownership; NSColorSpace ICC-profile-description lookup with lazy runtime
symbol resolution; NSWorkspace `URLsForApplicationsToOpenContentType:`
over LaunchServices with runtime-resolved open-role lookup; NSPrintOperation
copying print info in factory and setter; NSWindowController nib-path/owner
behavior; NSSegmentedControl segment resize regression checks; NSScroller
line/page action helpers and accessibility value; NSStatusItem image,
alternate-image, double-action, and highlight-mode slices; NSStatusBar
item collection snapshots; NSAnimation manual progress marks and chained
animations; NSColorList notification-suppressed mutations; NSPasteboard
owner-backed declarations and `releaseGlobally`; NSRulerMarker drag-anchor
offsets; NSSplitView priority-weighted resizing; NSCollectionView deferred
reuse and section-aware selection; NSStackView gravity moves; NSLevelIndicator
overflow-safe ticks; NSPathControl stale click/press cleanup; NSToolbarItem
autovalidation opt-out; NSPanel style validation; NSPageLayout presented
print-info state; NSFontPanel `panelFont`/multiple selection; NSSavePanel
content-type selection; and NSBrowser title/path behavior. Integration fixed
the batch's first compile surface: missing imports, ARC violations, the
`NSTableHeaderCell` missing `_useRTL` implementation, and nullability/
forward-declaration issues; `LSGetOpenRoles` and the ICC profile description
now resolve through lazy runtime symbols so the framework links on PureDarwin.

Remaining gaps include native rendering for colors, panels, alerts, toolbars,
and table/collection views; live desktop/first-window acceptance; and the
runtime symbol fallbacks when the target LaunchServices/CoreGraphics lack the
queried private symbols.

### Post-ef92ed3 batch (2026-12-30)

The latest exact artifact is
`AppKit/build/abi-pass-current-batch2/AppKit.framework/Versions/C/AppKit`,
SHA-256
`16d1fceed86bd3e10d96ab9b23506174c542e546e84fea0fa8fb592bb5365d26`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the existing cached 26.7 UIFoundation version warnings only.
`AppKit/build-smoke.sh` passed and all 13 host-window checks passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-post-ef92ed3-raw/comparison.json`. A fresh 28-class layout dump
matched all 28 memory layouts; 26 classes also match ivar type encodings, with
the known opaque `NSScreen` state and reserved `NSScrollView` flag names as
type-only differences. Desktop import classification in
`temp/abi-pass-post-ef92ed3-desktop.tsv` and its provenance sidecar reports
Finder 71 direct and 8 reexported names with 0 absent, and Dock 0 overlaps.
These are static results: no VM was booted and fixtures were not guest-run.

This pass added: NSImage named-image registration and representation lifecycle;
NSAlert suppression-button retention and button return codes; NSColorWell
drop-target validation; NSSearchField cancel-button visibility delegation;
NSButton mixed state, periodic timing, and key-equivalent dispatch;
NSPopover delegate lifecycle and behavior constants; NSPasteboard owner
provider callbacks and typed getters; NSPrintOperation run-lifecycle guards;
NSStatusBarButton image/title/menu/tooltip propagation and modal flag;
NSMenu popup highlight/cancellation, minimum width, delegate reconciliation,
and recursive autoenable refresh; NSWindow frame-autosave persistence, sheet
cycle prevention, first-responder eligibility, initial-first-responder focus,
recalculateKeyViewLoop, contentViewController forwarding, and key/main
transition guards; NSViewController preferred content size; NSSplitView
divider geometry/effective rects and priority-weighted resizing; NSTabView
reentrant-safe selection and control state; NSTableView row heights, selection
policy, and grid/intercell spacing; NSPageController delegate selection
callbacks; NSDraggingItem component providers; NSProgressIndicator animation
state; NSColorList indexed access and editing exceptions; NSGridView hidden
frames, cell ownership, and bounds rejection; NSScrollView
reflectScrolledClipView and content insets; NSView autoresizing, display
invalidation, and key-view traversal; NSPanel style validation, resignation
behavior, floating state, and works-when-modal; NSOutlineView expansion
traversal, row lookup, levels, and reload preservation; NSAccessibility
focused/child management and role descriptions; NSColorSpace equality/hash;
NSTextFieldCell placeholder/typesetting state; NSStepper stepping bounds;
NSGraphicsContext flipped state; and NSComboBox plus new NSFontManager and
NSPrintInfo slices. Integration fixed the batch's compile surface, including
NSPanel associated-state helpers, NSStatusBarButton's public menu surface, and
NSApplication presentation-option constants.

Remaining gaps include native rendering for colors, panels, alerts, toolbars,
and table/collection views; live desktop/first-window acceptance; and runtime
parity for the new compatibility extensions whose behavior is modeled from the
API surface rather than recovered inline.

### Rendering-gap batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-render-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`6903cbf054c5676919ebb3fb957cffd7d2f9989ce662b138e73df42ad5707912`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 353/353 encodings in
`temp/abi-pass-render-raw/comparison.json`; the fresh 28-class layout dump
matched all 28 memory layouts with 26 exact ivar type matches. Desktop import
classification in `temp/abi-pass-render-desktop.tsv` and its provenance sidecar
reports Finder 71 direct and 8 reexported names with 0 absent, and Dock 0
overlaps. Static evidence only; no VM was booted and fixtures were not
guest-run.

This pass closed documented rendering gaps: NSColor setFill/setStroke deliver
a CGColor through the current graphics context; NSAlert layout sizes for and
centers the accessory view; NSTableView gained rectOfRow/column, rowsInRect,
and row/column point hit testing; NSCollectionView gained
frameForItemAtIndex, layout-attribute geometry, and layout invalidation;
NSToolbar tiles item views across display/size modes; NSWindow recovers from
throwing responder callbacks during focus changes; NSImageView drawRect skips
non-intersecting dirty regions; NSButton gained showsBorderOnlyWhileMouseInside
and highlight:; NSClipView drawRect fills the background; NSMenu gained a
size computation; NSProgressIndicator draws via track/bar rect helpers;
NSScrollView autohide tiling avoids cross-axis visibility toggling; NSBox
normalizes box/border types; NSBrowser gained column selection, reload, and
width state; NSPathControl normalizes file-URL components; NSScroller
rectForPart geometry; NSLevelIndicator forwards rectOfTickMarkAtIndex:;
NSRulerView converts units/locations across orientations; NSAnimation curve
formulas match Tahoe's sinusoidal/ease behavior; and NSBezierPath gained
bezierPathByFlatteningPath.

Remaining gaps include rendered-pixel parity for the new drawing paths, live
desktop/first-window acceptance, and font-exact menu title measurement.

### macOS 26 glass and background views (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-glass-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`f83317ccb99bf3f5bdd116fef0a2fd458e9caf10141305331eebf77d97e34f67`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

This pass implemented the macOS 26 additions `NSGlassEffectView`,
`NSGlassEffectContainerView`, and `NSBackgroundExtensionView` (plus the
public `spacing`/`contentView` container surface and the Tahoe
`automaticallyPlacesContentView`/`disableAutomaticLayout` pairing), verified
against the Tahoe cache class dumps (`NSGlassEffectView` at
`0x7ff8437ef000`, `NSGlassEffectContainerView` at `0x7ff8437eb508`,
`NSBackgroundExtensionView` at `0x7ff843b6cef8`). Tahoe ivar order and
offsets are preserved exactly, including the 16-byte `_groupIdentifier`
region at 0x258, the 32-byte `observationToken` region at 0x218, and the
Tahoe ivar name `__path` at 0x278.

Against this exact target, the comparison set in
`tools/appkit-abi/src/main.rs` grew to 31 classes and
`AppKit/first-window-raw-selectors.json` to 378 pairs. The result in
`temp/abi-pass-glass-raw2/comparison.json` is 378/378 method encodings and
31/31 memory layouts matching, with 26 exact ivar type matches; the five
type-only differences are the Tahoe dump's unknown-type markers (`?`) on
`NSScreen`, `NSScrollView`, and the three new glass/background classes.
Desktop import classification in `temp/abi-pass-glass-desktop.tsv` reports
Finder 71 direct and 8 reexported names with 0 absent, and Dock 0 overlaps.
Static evidence only; no VM was booted and fixtures were not guest-run. The
glass material rendering itself (CoreUI/vibrancy plumbing) remains a
documented TODO behind the setter invalidation surface.

### Controller and panel behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-control-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`9f145050aa9aca0a97c08afb5602df4e9dfa00b165198e521baceb93556bdc87`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-control-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-control-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added: NSOutlineView parentForItem validation with levelForItem
delegation; NSTabView tab-position/border bit normalization and invalidation;
NSSplitView isSubviewCollapsed; NSPrintOperation showPanels combined flags;
NSViewController ordered child insertion and forward-move index adjustment;
NSTableColumn header/data-cell lifecycle with owning-table reload;
NSFontPanel reference-aligned selection comparison; NSPrintInfo
orientation-aware rectForPage and imageablePageBounds; NSWorkspace
synchronized notificationCenter and URL-open failure handling; NSColorPanel
deferred non-continuous target/action delivery; NSGraphics rectangle
intersection/union/inset/offset helpers; and NSWindowController document
attachment coordination.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, and
live desktop/first-window acceptance.

### Cell and toolbar-item behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-cells-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`cb05b4f33b31aaebb4644d535a6fc6709b3e1815c546482e3207188939118cc5`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-cells-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-cells-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added: NSActionCell weak-target storage; NSTextFieldCell
editability/selectability with cached text-color invalidation;
NSTableHeaderCell custom sort-indicator override; NSTableRowView
previous/next-row selection and drop-emphasis invalidation; NSTableCellView
backgroundStyle outlet redraw; NSMenuToolbarItem showsIndicator forwarding;
NSSearchToolbarItem replacement-field synchronization; NSRulerMarker
Tahoe-faithful markerLocation storage; NSDraggingImageComponent atomic
key/contents accessors; NSGridView row/column move helpers;
NSPageController delegate-callback selection consistency; and NSPopover
detach lifecycle with delegate guards.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, and
live desktop/first-window acceptance.

### Responder and split-view controller behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-responder-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`7bad39a1e8df28601780a3cda1b4cf863b06c5ecfb5c957342e7df158bb21399`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-responder-raw/comparison.json`. Desktop import classification
in `temp/abi-pass-responder-desktop.tsv` reports Finder 71 direct and 8
reexported names with 0 absent, and Dock 0 overlaps. Static evidence only; no
VM was booted and fixtures were not guest-run.

This pass added: NSText rich-text normalization and invalid-range rejection;
NSResponder cycle-safe nextResponder assignment; NSEvent type-gated
clickCount; NSComboBox data-source-aware completion; NSGraphicsContext
per-thread push/pop stack; NSCursor mouse-entered/exited tracking state;
NSStepper numeric objectValue clamping; NSSplitViewItem collapsed-state
transitions; NSStatusBar dispatch_once system singleton;
NSSplitViewController split-item lifecycle reconciliation;
NSTabViewController tabStyle invalidation; and six Tahoe-backed desktop
window notification constants (public declarations still pending).

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, and
live desktop/first-window acceptance.

### Color and glass behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-color-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`6c2c745a162ae82c12fb08efcc7a521891f898a3ffa247807de4b3bcc7468914`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-color-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-color-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added: NSPageLayout per-panel lifecycle cleanup; NSPasteboard
class-based readability checks and synchronized type state; NSColorWell
active color-panel synchronization; NSColorList private rename validation;
NSColorSpace extended-range detection; NSFontManager weight/trait helpers
with CoreText-backed descriptors; NSImage lazy size derivation;
NSScreen deviceDescription snapshots; NSPanel performKeyEquivalent;
NSGlassEffectView `_cornerConfiguration` with the new `NSViewCornerConfiguration`
and `_NSCornerRadius` classes (Tahoe factories `fixedRadius:` /
`configurationWithRadius:`); and NSBackgroundExtensionView intrinsic-size
content placement.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, and
live desktop/first-window acceptance.

### Window and scroll behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-window-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`94d31aa369108d637f244c15c336747fca3f3e1d36106ae5338e37f72b31bc59`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-window-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-window-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added: NSWindow resize-notification posting; NSMenu live popup row
synchronization on item insert/remove; NSButton image scaling with layout
application; NSTableView column lookup and ownership-validated add/remove;
NSScrollView autoforwardsScrollWheelEvents state; NSCollectionView
backgroundColors with clip-view redraw; NSImageView allowsCutCopyPaste menu
validation; NSClipView `_pinDocRect` viewport pinning; NSProgressIndicator
observed-progress synchronization; NSStackView detached-view reattachment;
NSVisualEffectView window-key-state resolution; and NSSearchField
recent-search list normalization. The six Tahoe window notification
constants gained public declarations in `NSDesktopConstants.h`.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, and
live desktop/first-window acceptance.

### New-class batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-newclass-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`25fda36444096d98b87505c66efe497ef18c176459de16afddcb1ea827d7040e`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-newclass-raw/comparison.json`. Desktop import classification
in `temp/abi-pass-newclass-desktop.tsv` reports Finder 71 direct and 8
reexported names with 0 absent, and Dock 0 overlaps. Static evidence only; no
VM was booted and fixtures were not guest-run.

This pass added five classes: NSDrawer (state/edge constants, delegate
guards, offsets, toggle behavior), NSSound (name lookup, volume/loop state,
playback transitions with a state-only playback TODO), NSHelpManager
(singleton, context-help mode, help-book validation), NSForm (entry
insert/remove/lookup over NSMatrix), and NSMatrix (row/column/selection
surface with Tahoe ivar layout). The framework now links the staged
UniformTypeIdentifiers for NSSavePanel's legacy `allowedFileTypes` extension
resolution, and the build-only shadow SDK carries the MIG-generated mach
headers plus a compat xpc header. Improvement slices also landed for
NSStatusItem visibility transitions, NSOpenPanel Tahoe-style result
forwarding, NSSavePanel legacy file types, NSToolbar identifier validation,
NSViewController presentation tracking, NSTextField placeholder variant
arrays, and NSScroller thumbing state.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement,
live desktop/first-window acceptance, and the broader NSMatrix/NSDrawer
behavior surfaces beyond their initial slices.

### Browser, ruler, and misc behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-misc-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`f0249f8c1eeea1feddfb6828ed0f5041b553fc215d1fa0cae8bcdb08ca6a7de0`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-misc-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-misc-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added: NSBrowser `pathToColumn:` and clamped column scrolling;
NSBox mnemonic title assignment; NSOutlineView `childIndexForItem:`;
NSPathControl `pathControl:willDisplayPathItem:` display callbacks;
NSBezierPath `containsPoint:` with winding rules; NSAnimation
nonblocking-threaded timing; NSDraggingItem frame normalization;
NSGraphics `NSDivideRect`; NSPageController delegate-view guards;
NSRulerView thickness/layout invalidation; NSTabViewItem tooltip copy; and
NSWorkspace legacy `openURL:` validation.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement,
live desktop/first-window acceptance, and the broader NSMatrix/NSDrawer
behavior surfaces beyond their initial slices.

### Twenty-slice behavior batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-twenty-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`af4d1802787b95543a0159d1c0ed6926f1767cf706717c142c9473bfad105f81`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-twenty-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-twenty-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added two classes, NSBrowserCell (branch/leaf/loaded state with
image management) and NSMenuView (menu-backed item lookup, highlight state,
item-change invalidation), plus improvement slices: NSAlert help-button tag
safety; NSApplication currentEvent tracking; NSCell attributed-string and
formatter accessors; NSColorPanel attachColorList/detachColorList;
NSFontManager availableMembersOfFontFamily; NSGridView merged-boundary
expansion; NSImage bestRepresentationForRect; NSMenuToolbarItem menu
lifetime; NSPopUpButton pullsDown state; NSPrintInfo job disposition;
NSSegmentedControl label hiding; NSWindowController autosave names;
NSLevelIndicator tiered capacity; NSSlider range state; NSStepper bounds
invalidation; NSDrawer content-size bounds; NSSound volume/delegate
handling; and NSMatrix prototype/cell-class management.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, and the broader NSMatrix/NSDrawer/NSMenuView
behavior surfaces beyond their initial slices.

### Twelve-slice core batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-twelve-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`20f7525385a20a971d5db5d5dec68f5b732dd57b337612caca14e1fa82caf9ad`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-twelve-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-twelve-desktop.tsv` reports Finder 71 direct and 8 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass added improvement slices across the core classes: NSView tooltip
storage/access; NSMenuItem hiddenOrHasHiddenAncestor with submenu ancestor
walks; NSControl enabled-state propagation to the cell with redraw; NSColor
cached standard/system color factories; NSGraphicsContext
graphicsContextWithCGContext:flipped:; NSResponder
supplementalTargetForAction:sender: (nil, matching Tahoe's base); NSEvent
NSEventModifierFlagDeviceIndependentFlagsMask; NSText scrollRangeToVisible:
with range validation; NSPopover anchor-state sync on close; NSOpenPanel
superclass-dispatch accessory-disclosure forwarding; NSSavePanel directoryURL
fixture coverage; and NSPrintOperation per-thread currentOperation with
save/restore through runOperation.

One integration fix was required: the NSOpenPanel disclosure helpers'
typed-alias declarations needed `_objc_msgSendSuper2` asm labels (Mach-O
symbols carry a leading underscore) to link against the staged libobjc.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, and the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices.

### Twenty-slice core batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-twentycore-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`40be40be68498a66fdc9a58f0d6861c973fe762c6e105e11d419ea0450fb9b5b`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-twentycore-raw/comparison.json`. Desktop import classification
in `temp/abi-pass-twentycore-desktop.tsv` reports Finder 72 direct and 7
reexported names with 0 absent, and Dock 0 overlaps. Static evidence only; no
VM was booted and fixtures were not guest-run.

This pass added two classes, NSFont (CoreText-backed factories, accessors,
copy, and coding) and NSDocumentController (shared singleton with ordered
document tracking), plus improvement slices: NSButton type-aware click
behavior with NSButtonType constants; NSStatusItem custom-view accessors;
NSBox content layout with border and title insets; NSBrowser selection-path
filtering; NSClipView document-bounds reflection hooks; NSColorWell redraw
forwarding; NSImageView idempotent setters; NSOutlineView expansion/collapse
delegate callbacks and notifications; NSPasteboard dataForType/setPropertyList
conversions; NSProgressIndicator intrinsic sizing; NSRulerView accessory-view
layout sync; NSScrollView flashScrollers; NSSplitView delegate resize
notifications; NSTabView delegate-response bitfield handling; NSTableView
rowHeight invalidation; NSTextField textShouldEndEditing; NSToolbar insertion
lifecycle with delegate re-checks; and NSWorkspace shared URL-opening
validation with the LaunchServices completion path.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices, and the 105 tracked TODO items across AppKit/src.

### Twelve-slice TODO batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-todo-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`5edbe735f30b6f86feb40b060dc494014beb14231f7b439c8fc6763234a4292c`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-todo-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-todo-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This TODO-driven pass addressed tracked code TODOs across twelve classes:
NSCell hasValidObjectValue with validity flags in the value setters;
NSDraggingItem lazy copied image-components resolution; NSComboBox
case-insensitive completion with case-only-duplicate uniqueness; NSAlert
accessory-view frame preservation across reflows; NSStackView detached-view
axis remapping on orientation changes; NSPageController
_navigateToIndex:animated: with delegate and view-controller preparation;
NSMenu update reentrancy guarding; NSHelpManager contextHelp map
bookkeeping; NSTableCellView background-style subtree propagation;
NSTableRowView validated column view management; NSGlassEffectView
CGPathRetain/Release ownership with key-state and hidden refresh; and
NSImage NSImageHintRepSize hint selection.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, and the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices.

### Twelve-slice chrome batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-chrome-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`3475c27f4dc3ad4fdbe176f951a0af720aca3c62b65041b9fc274cbaca9e38d7`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-chrome-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-chrome-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSText delegate
change notifications; NSImageView cell-aware editability;
NSSegmentedControl selection/redraw consistency with disabled-segment
clearing; NSTabView tabViewType setter hardening; NSClipView
scrollRectToVisible with inset-adjusted range math; NSGraphicsContext
native CGContext synchronization for property setters and save/restore;
NSRulerView custom measurement-unit registration; NSLevelIndicator
view-to-cell synchronization via updateCell; NSBrowserCell -set state;
NSBrowser reloadColumn selection-cache repair; NSWindowController
shouldCloseDocument delegation; and NSPrintInfo page-format validation with
paper sizes.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, and the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices.

### Twelve-slice controllers batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-controllers-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`75bf257ff8c40bf03512d59d97e788b435105cb43db7a438afba78965b0c92e1`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-controllers-raw/comparison.json`. Desktop import classification
in `temp/abi-pass-controllers-desktop.tsv` reports Finder 72 direct and 7
reexported names with 0 absent, and Dock 0 overlaps. Static evidence only; no
VM was booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSMatrix selection
state with bounds-checked coordinates; NSForm matrix-backed entry
management with cellAtIndex; NSDrawer reentrant open/close transitions;
NSViewCornerConfiguration container-concentric corner radii; NSFontPanel
shared-font-manager synchronization; NSColorPanel
NSColorPanelColorDidChangeNotification posting; NSSplitViewItem
override-aware holding priorities; NSSplitViewController double-click
collapse delegates; NSBackgroundExtensionView intrinsic placement
resolution; NSGlassEffectContainerView frame pinning with blending-style
propagation; and NSGraphics NSStandardizeRect with hardened NSDivideRect.

Two integration fixes were required: NSFontManager.o (pre-existing source,
never wired into the build script) was compiled and linked, resolving the
NSFontPanel class reference; and NSFontManager.m compile errors (missing
objc/message.h import, un-declared selector sends on id receivers, one
unbridged CF cast, and bare interface names rejected as expressions by the
staged clang, which requires NSFont.class) were fixed at integration.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, and the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices.

### Twelve-slice lifecycle batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-lifecycle-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`7e1ee17bf76a30c8a9c2637f3d5cf5e28a9727e277a406b875e8aeafb16146c8`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-lifecycle-raw/comparison.json`. Desktop import classification
in `temp/abi-pass-lifecycle-desktop.tsv` reports Finder 72 direct and 7
reexported names with 0 absent, and Dock 0 overlaps. Static evidence only; no
VM was booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSMatrix mode
accessors in the ABI-preserved flag bits; NSSavePanel content-type
validation; NSWorkspace fullPathForApplication with LaunchServices lookup;
NSComboBox selection-change notifications; NSHelpManager validated Help
Book registration; NSStackView equal-spacing distribution with leading-edge
anchoring; NSPageController delegate capability caching; NSTableRowView
drawBackground/drawSelection/drawDraggingDestinationFeedback hooks; NSMenu
update reconciliation after delegate removals; NSPopover reentrant
presentation handling; NSView hidden-state and appearance dispatch through
descendants with recursive viewWithTag; and NSAlert panel resizing during
re-layout.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), font-exact menu title measurement, live
desktop/first-window acceptance, dynamic appearance-aware NSColor system
colors, and the broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond
their initial slices.

### Twelve-slice metrics batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-metrics-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`ac53ae1f873d6c6cb4ca82e9a54f49ec7d9d5741f3d9e1f359a11e5c1a6b6731`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-metrics-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-metrics-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSText visual-state
validation with range-clamped selection; NSComboBox completion count
snapshots; NSAlert CoreText-measured button sizing with 72-220 point bounds;
NSImage resizingMode accessors; NSTableCellView styling and tint-refresh
hooks; NSForm entry-width and interline-spacing state;
NSSegmentedControl segment insertion/removal with selection remapping;
NSWorkspace openFile with absolute-URL delegation; NSDraggingItem lazy
setDraggingFrame:contents: providers; NSView ancestor-aware layout
invalidation; NSClipView bounded autoscroll with penetration-depth steps;
and NSImageView TIFF copy/cut export with editability gates.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), live desktop/first-window acceptance,
dynamic appearance-aware NSColor system colors, NSImageView paste import
(pending a TIFF decoder), and the broader NSMatrix/NSDrawer/NSMenuView
behavior surfaces beyond their initial slices.

### Twelve-slice panels batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-panels-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`79b3104554f6fd6d6cbb310cf57cc198c236bbef5197a7c66f27a21151914300`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-panels-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-panels-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSWindowController
pre-load frame autosave application through loadWindow; NSView
invalidateIntrinsicContentSize ancestor propagation;
NSSplitViewController pane thickness clamping for divider positions;
NSSplitViewItem behavior enum state with Inspector/Sidebar predicates;
NSTabViewController child-title propagation to tab and toolbar labels;
NSPageController arranged-objects hardening with snapshot clearing and
delegate flag refresh; NSStackView idempotent setViews:inGravity:
reconciliation; NSLevelIndicator ratingImage/ratingPlaceholderImage support;
NSTabView contentRect/minimumSize geometry; NSBrowserCell
_currentImageWithView: alternate-image selection; NSHelpManager
context-help mode transition notifications; and NSMenu case-insensitive
letter matching for key equivalents.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), live desktop/first-window acceptance,
dynamic appearance-aware NSColor system colors, NSImageView paste import
(pending a TIFF decoder), NSMenu keyboard-layout keyCode translation, and the
broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond their initial
slices.

### Twelve-slice glass batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-glass-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`ed0c4ca4ee138e9dc7ca4c5a2f3b33a33944e718c6a9b0798930cb05108a60c6`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison remains 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-glass-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-glass-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass addressed tracked TODOs across twelve classes: NSAlert style-aware
text-column sizing; NSBrowser titled/separatesColumns setters with visible
column validation; NSDraggingItem Tahoe-matched dealloc teardown; NSText
size-bound normalization and idempotent resize setters; NSComboBox
indexOfItemWithStringValue hardening; NSLevelIndicator tick-value
delegation with midpoint fallback; NSImage representation-provider sizes
with derived-size refresh; NSView cornerRadius state with selective
descendant invalidation; NSViewCornerConfiguration bounds-height capsule
radii; NSBackgroundExtensionView clipsToBoundsToSafeArea state;
NSBrowserCell _currentBranchImageWithView: selection; and NSGlassEffectView
immediate content-view synchronization on frame and bounds changes.

Remaining gaps include rendered-pixel parity for the new drawing paths, glass
material rendering (CoreUI/vibrancy), live desktop/first-window acceptance,
dynamic appearance-aware NSColor system colors, NSImageView paste import
(pending a TIFF decoder), NSMenu keyboard-layout keyCode translation, and the
broader NSMatrix/NSDrawer/NSMenuView behavior surfaces beyond their initial
slices.

### Twelve-slice snapshot batch (2026-12-31)

The latest exact artifact is
`AppKit/build/abi-pass-snapshot-batch/AppKit.framework/Versions/C/AppKit`,
SHA-256
`2d6419099e96e11d48ced3cf4174225d62548c577434f9c8fbcadf47d2ccfc1f`.
The PureDarwin 26.5 cross-build completed for the framework and all fixtures
with the cached UIFoundation version warnings only, all 13 host-window checks
passed, and `AppKit/build-smoke.sh` passed.

Against this exact target, the raw comparison reports 378/378 encodings and
31/31 memory layouts (26 exact ivar types) in
`temp/abi-pass-snapshot-raw/comparison.json`. Desktop import classification in
`temp/abi-pass-snapshot-desktop.tsv` reports Finder 72 direct and 7 reexported
names with 0 absent, and Dock 0 overlaps. Static evidence only; no VM was
booted and fixtures were not guest-run.

This pass completed the trailing-gaps sweep across twelve classes: NSBrowser
preparedCellAtRow:inColumn: with browser:willDisplayCell:atRow:column:
invocation; NSPopover positioningRectIsBounds flag synchronization;
NSHelpManager traversal-safe Help Book path validation; NSCell
same-object set reassignment with cache invalidation; NSPageController
bounded per-identifier controller reuse caches; NSTabView
usesSegmentedControl and takeSelectedTabViewItemFromSender:; NSMenu
CoreText glyph-advance title measurement replacing the character-count
estimate; NSGlassEffectView corner-radius clamping with half-edge uniform
limits; NSStackView RTL-aware leading/trailing alignment; NSView
wantsLayer/layer accessors on Tahoe's atomic flags; NSBrowserCell
imageRectForBounds: proportional downscaling and centering; and NSWorkspace
selectFile:inFileViewerRootedAtPath: with Finder-replacement delegation.

### Current first-window ABI recheck (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`6c14bac37d0ab4572bf073613204162ed9065d01b2a172c17d0e404bd16452cc`.
It was rebuilt from this checkout with the PureDarwin 26.5 SDK. Cached Tahoe
26.7 UIFoundation was used only as the link-time reexport input.

The expanded raw selector manifest covers 394 methods. The exact-binary
comparison reports 394 matching Tahoe encodings, zero mismatches, and matching
memory layout for all 31 inventoried classes; 27 also match ivar type
encodings. The four remaining opaque/reserved type surfaces are
`NSBackgroundExtensionView`, `NSGlassEffectContainerView`, `NSGlassEffectView`,
and `NSScreen`. Reports are in `temp/abi-pass-batch8-raw/comparison.json`. This
batch advances EventRef translation, screen visible-frame/menu-bar exclusions,
status-item responder-chain routing, save/open filtering and folder creation,
graphics pattern/swatch drawing, stack/grid baseline hooks, responder touch and
NSNib loading, CADisplayLink animation timing and drag snapshots, glass
constraints/clipping, form/combo popup behavior, popover/drawer presentation,
CoreText tab labels and transitions, cell tracking/drawing/sizing,
small-control visuals, and AIFF/CAF/MP3 sound metadata plus special
color-space IDs. All 15 new batch fixtures cross-link against this exact
binary.

Against this same binary, the export-trie import audit reports Finder 72 direct
exports and 7 through the inspected UIFoundation reexport, with zero absent;
Dock has zero AppKit name overlaps. Exact artifact hashes are in
`temp/abi-pass-batch8-imports.tsv.provenance.tsv`. Two additional static audits
separate unverified candidate signals: the method-name audit finds 530 shared
`__objc_methname` strings in Finder and 148 in Dock
(`temp/abi-pass-batch8-selector-names.tsv`), while the dynamic-lookup inventory
records Finder 3 lookup-API import candidates and 6 literal candidates, Dock 2
and 4 (`temp/abi-pass-batch8-lookups/evidence.tsv`). Shared names do not prove
selector references or calls, and lookup imports/literals do not prove dynamic
resolution. This is static ABI and name evidence only: fixtures cross-link but
were not executed, and the framework has not been loaded in a guest. The
first-window gate remains open.

### First-window lifecycle, focus, and cursor batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`e4cf662c4fbaef9e9008b209154a21592b979d67c5b98a61d44e1e13b4dfd5c3`.
It was rebuilt from this checkout with the PureDarwin 26.5 SDK; cached Tahoe
26.7 UIFoundation served only as the link-time reexport input. The host-window
suite (all 13 C checks), `AppKit/build-smoke.sh`, the ICC-profile host check,
the Mach-O load-command fixture, and the `appkit-progress` and `appkit-abi`
Rust tests all pass.

The expanded raw selector manifest covers 403 methods. The exact-binary
comparison reports 403/403 matching Tahoe encodings, zero mismatches, and
31/31 matching memory layouts; 27 classes also match their complete ivar type
encodings. The four remaining opaque/reserved type surfaces are
`NSBackgroundExtensionView`, `NSGlassEffectContainerView`, `NSGlassEffectView`,
and `NSScreen`; `NSScrollView`'s anonymous `{?=...}` flags encoding now matches
Tahoe exactly. The nine newly manifest-pinned selectors are `NSView`
`visibleRect`, `convertSize:toView:`, `convertSize:fromView:`, and
`centerScanRect:`; `NSEvent` `subtype`, `data1`, and `data2`; and `NSWindow`
`isMovable`/`setMovable:`. Reports are in
`temp/abi-pass-batch9-raw/comparison.json`. The ABI baseline regression is
`tests/test_appkit_abi_baseline.py` and now provides the evidence for the
`abi-baseline` progress gate.

Against this exact binary, the export-trie import audit reports Finder 72
direct exports and 7 through the inspected UIFoundation reexport, zero absent,
and Dock zero AppKit name overlaps (`temp/abi-pass-batch9-desktop.tsv` with a
SHA-256 provenance sidecar). Import overlap remains static name evidence, not
runtime binding or desktop compatibility. The method-name audit finds 535
shared `__objc_methname` strings in Finder and 148 in Dock
(`temp/abi-pass-batch9-selector-names.tsv`), while the dynamic-lookup inventory
records Finder 3 lookup-API import candidates and 6 literal candidates, Dock 2
and 4 (`temp/abi-pass-batch9-lookups/evidence.tsv`). Shared names do not prove
selector references or calls, and lookup imports/literals do not prove dynamic
resolution.

This batch advances the first-window lifecycle and desktop surface:
WindowServer `WS_EV_FOCUS_IN`/`WS_EV_FOCUS_OUT` route into window key/main state
without fighting another application for focus; key, main, move, resize,
screen-change, miniaturize, deminiaturize, and close transitions post the
Tahoe notification constants and invoke optional delegate callbacks; titlebar
dragging and double-click zoom use the existing validated frame move path;
image-backed `NSCursor` uploads premultiplied BGRA pixels and hotspot metadata
through the WindowServer registered-cursor wire (host-tested message layout);
`NSView` gains `visibleRect`, size conversion, and `centerScanRect:` with a
depth-bounded hierarchy conversion kernel; the renderer skips hidden subtrees,
clips to ancestor bounds, and propagates draw/flush errors; NSScreen refreshes
multi-display geometry with main-queue change notifications; and views,
controllers, panels, toolbars, scrollers, color lists, animations, stack/grid
layout, rulers, menus, controls, and status items receive the scoped behavior
updates summarized in `todo.md`. Additional focused fixtures cross-link
against this exact binary.

No VM was booted. The framework has not been loaded in a pearOS guest and the
first-window launch/draw/interact/close acceptance gates (`framework-load` and
`first-window`) remain open. This section records static ABI, host-test, and
cross-build evidence only.

### Behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`07ee955912961d62945bf28797b094ccb4faeb818e108524430b073d3bf1e68c`.
It was rebuilt with the PureDarwin 26.5 SDK; all 13 host C checks,
`AppKit/build-smoke.sh`, the ICC-profile host check, the Mach-O load-command
fixture, the ABI baseline regression, and `appkit-progress --check` pass.

The 403-method raw comparison remains 403/403 matching Tahoe encodings with
31/31 matching memory layouts and 27 exact ivar-type class matches
(`temp/abi-pass-batch10-raw/comparison.json`). Against this exact binary the
desktop import audit reports Finder 72 direct exports and 7 via the inspected
UIFoundation reexport with zero absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch10-desktop.tsv`). The method-name audit finds 537 shared
`__objc_methname` strings in Finder and 148 in Dock
(`temp/abi-pass-batch10-selector-names.tsv`); dynamic lookup inventories remain
Finder 3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch10-lookups/evidence.tsv`). These remain static checks.

This batch advances behavior fidelity across the framework: NSWindow shared
traffic-light/titlebar metrics, appearance-specific titlebar colors, inactive
visual refresh, and finite-frame validation; NSAlert Escape/window-close abort
routing; NSEvent gesture storage and event geometry; NSScreen CoreGraphics
display names/UUIDs/rotation/refresh metadata; NSGraphics finite-rect and
pattern-phase guards; NSTextField explicit translated-input handling and
editor synchronization; NSRulerView origin sync and marker notifications;
NSStackView gravity-area constraints and guarded grid placement; NSScroller
distinct accessibility elements; NSTableView registered-nib instantiation,
sort-indicator sync, and binary-search row lookup; NSWorkspace LaunchServices
ASN resolution and reveal validation; NSMenu clipped scrollable viewport;
NSView/renderer hierarchy cycle guards, backing-scale alignment, alpha-aware
hit testing, and visible-rect snapshots; NSButton structured bezel metrics and
continuous cell state; NSDrawer edge-aware resize dragging and split-view
priority/guards; NSColor native Lab/profile RGB derivation and broader catalog
discovery; NSPrintInfo/NSPrintOperation/NSPageLayout validated settings and
controls; tab/page transition geometry and snapshot caching; save/open panel
security-scope checks and service completion relay; and responder-chain
key-equivalent dispatch with a sound-backed beep fallback. New fixtures
cross-link against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Second behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`24855196b68fb052fb2db33aad0d984fddbfc113b6a02f7ea5eab13199d4b5f4`.
It was rebuilt with the PureDarwin 26.5 SDK; the host-window C suite, build
smoke test, ICC check, Mach-O load-command fixture, and the ABI baseline
regression pass. The 403-method raw comparison remains 403/403 matching Tahoe
encodings with 31/31 matching memory layouts and 27 exact ivar-type matches
(`temp/abi-pass-batch11-raw/comparison.json`). The desktop import audit reports
Finder 72 direct exports and 7 via the inspected UIFoundation reexport, zero
absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch11-desktop.tsv`). The method-name audit finds 544 shared
`__objc_methname` strings in Finder and 150 in Dock
(`temp/abi-pass-batch11-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch11-lookups/evidence.tsv`). These remain static checks.

This batch deepens the first-window and framework surface: screen-constrained
window movement, style/collection/fullscreen state, configurable titlebar
double-click and semantic NSColor chrome; per-display NSScreen color spaces,
display modes, depth, and IOKit metadata; NSEvent gesture factories/accessors;
deferred NSApplication termination during modal sessions; structured
NSTextField input-translator hook, undo snapshots, copy/cut/paste, and
CoreText-backed NSText wrapping; clipped NSMenu scroll indicators and
press/release activation; NSScroller line/page repeat and overlay hit testing;
opt-in NSAlert suppression keyed by controller identifier; save-panel service
proxy probing, bookmark roundtrips, and security-scope retention; NSColorList
archive preservation and color-panel picker persistence; bundle `Assets.car`
named-image probing; order-preserving toolbar reorder; opt-in NSView hierarchy
diagnostics and finite coordinate guards; size-aware button metrics and
attributed cell drawing; drawer resize hit target and split-divider autosave;
rotated side-tab labels and page snapshot caching; NSAnimationContext grouping;
NSPasteboardItem and class-based object helpers; NSRunningApplication plus
workspace launch/termination diff notifications and file operations; and an
optional Core Printing dlsym bridge. New fixtures compile and cross-link
against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Third behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`46b8c95ddc8ca7cd1dba70655c9a89d6566389acbc54e04ae33952a6de2b395f`.
It was rebuilt with the PureDarwin 26.5 SDK; the host-window C suite, build
smoke test, ICC check, and ABI baseline regression pass. The 403-method raw
comparison remains 403/403 matching Tahoe encodings with 31/31 matching memory
layouts and 27 exact ivar-type matches
(`temp/abi-pass-batch12-raw/comparison.json`). The desktop import audit reports
Finder 72 direct exports and 7 via the inspected UIFoundation reexport, zero
absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch12-desktop.tsv`). The method-name audit finds 544 shared
`__objc_methname` strings in Finder and 150 in Dock
(`temp/abi-pass-batch12-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch12-lookups/evidence.tsv`). These remain static checks.

This batch extends the framework across previously thin slices: collection-view
selection veto/hit testing/keyboard movement/insert-delete reloads; browser
preview columns and delegate column titles; visual-effect guarded layer
refresh with color fallback; Ogg Opus/Vorbis sound durations and escaped help
queries; screen-capped popovers with Escape dismissal; document untitled-type
selection and NSNib window loading; CoreText font substitution rejection and
weight clamping; combo-box keyboard selection, search-field actions, and popup
edge models; stepper/segmented keyboard behavior; matrix double-action and
cell detachment; bounded level-indicator slot/tick drawing; dragging component
fallback carryover; view-controller bundle lookup/transitions/segues;
formatter-backed field validation and marked-text undo; alert cancel key
equivalents and key-window restoration; stack equal-centering constraints and
merged-grid track growth; save-panel service cancellation/error relay;
image-backed CGPattern colors and external picker registry; toolbar item-group
width/selection/display-mode handling; and print operation PDF/spool hooks with
page-layout printer controls. New fixtures compile and cross-link against this
exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Fourth behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`7e5ed0b72925d53bd9f66e19097a4aa252ab1617ccde8666bf51961fe292b2aa`.
It was rebuilt with the PureDarwin 26.5 SDK; the host-window C suite, build
smoke test, and ABI baseline regression pass. The 403-method raw comparison
remains 403/403 matching Tahoe encodings with 31/31 matching memory layouts and
27 exact ivar-type matches (`temp/abi-pass-batch13-raw/comparison.json`). The
desktop import audit reports Finder 72 direct exports and 7 via the inspected
UIFoundation reexport, zero absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch13-desktop.tsv`). The method-name audit finds 545 shared
`__objc_methname` strings in Finder and 150 in Dock
(`temp/abi-pass-batch13-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch13-lookups/evidence.tsv`). These remain static checks.

This batch completes deeper framework behavior: validated multi-display
Cocoa-to-server rectangle conversion; NSBox measured title-cell storage and
system color probes; legacy .clr/plist color-list parsing; accessibility hit
testing/selected state/notification forwarder; safer partial-range PDF print
behavior; extended NSColor component preservation and panel alpha persistence;
NSBezierPath finite guards, element-cache fix, and blend/pattern fills;
NSMenuItem mixed-state/NSCopying fixes; slider RTL/flipped geometry; CoreUI
image rendition conversion and cache invalidation; scroller hover/fade
generation safety; NSWindow fullscreen/zoom guards and collection policy
normalization; symmetric window-controller ownership and nib exception
fallback; collection-view visible-element queries and supplementary
positioning; versioned event metadata (phases, coalescing, counts) with legacy
fallback; localized alert cancel roles, nested-sheet rejection, and did-end
delegate notification; nested animation-context completion tracking; TIS/
UCKeyTranslate probes plus CoreText selection/insertion-point editing; toolbar
palette drag reorder/group/search improvements; and stack compression
priorities with intrinsic/constraint grid mirroring. New fixtures compile and
cross-link against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Fifth behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`e0e61cab8d0a87aa4530dd1a34a06fba4f2482e350eb0180aac15db56727293e`.
It was rebuilt with the PureDarwin 26.5 SDK; the host-window C suite, build
smoke test, and ABI baseline regression pass. The 403-method raw comparison
remains 403/403 matching Tahoe encodings with 31/31 matching memory layouts and
27 exact ivar-type matches (`temp/abi-pass-batch14-raw/comparison.json`). The
desktop import audit reports Finder 72 direct exports and 7 via the inspected
UIFoundation reexport, zero absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch14-desktop.tsv`). The method-name audit finds 549 shared
`__objc_methname` strings in Finder and 152 in Dock
(`temp/abi-pass-batch14-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch14-lookups/evidence.tsv`). These remain static checks.

This batch closes further TODOs: glass-edge Auto Layout constraints and style
material; title-visibility validation and inactive titlebar activation;
pasteboard item providers; FLAC/CAF/MP3 duration parsing and sound backend
hooks; tablet fallback and routed gesture events; combo incremental search,
preferred-edge popups, search scope/menu; accessibility transport probes and
parent-relative hit testing; IODisplayProfile screen fallback; popover
lifecycle notifications and detachment; independent NSForm alignment and
NSMatrix drag tracking; nib bundle fallback; collection-view incremental
remapping/reuse; save-panel hidden extension and key restoration; text
dead-key/modifier composition and structured field bezel; segmented-style tabs
and page easing; visual-effect backdrop probing and NSView scale observation;
view-controller nib/storyboard fallback; drawer persistence and ruler a11y
panel model; LaunchServices lifecycle/icon probes; control size/tint metrics
and rating images; and PDFKit page-range extraction with native PM paper
enumeration. New fixtures compile and cross-link against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Sixth behavior fidelity batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`fa449b9cf389ee2352289b51f37158f9b1e3d35fecc509dfd1fe3b3e20a0bbda`.
It was rebuilt with the PureDarwin 26.5 SDK; the host-window C suite, build
smoke test, and ABI baseline regression pass. The 403-method raw comparison
remains 403/403 matching Tahoe encodings with 31/31 matching memory layouts and
27 exact ivar-type matches (`temp/abi-pass-batch15-raw/comparison.json`). The
desktop import audit reports Finder 72 direct exports and 7 via the inspected
UIFoundation reexport, zero absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch15-desktop.tsv`). The method-name audit finds 549 shared
`__objc_methname` strings in Finder and 152 in Dock
(`temp/abi-pass-batch15-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch15-lookups/evidence.tsv`). These remain static checks.

This batch resolves the remaining explicit code TODOs that the local APIs
allow: popover chrome overlay arrow/border; collection-view flow/grid fallback
geometry and staged updates; stack priority defaults; combo-box dedicated
screen-positioned popup window; ColorSync profile probing and color-list cache
refresh; hardened TIS source tracking and layered field bezel/focus ring; tab
provider probing with segmented-control fallback; level-indicator/slider/
stepper provider probes and rating symbols; NSForm temporary field editing
with validation; async document-review Save/Don't Save/Cancel flow; workspace
reveal transport probing; pearOS accessibility service probes; tablet
point/proximity pressure decoding; runtime-discovered pasteboard service
adapter; documented WindowServer fullscreen/event-wire limits with transport
tests; renderer alpha propagation and finite autoresizing guards; color
pattern cleanup/device-space fast paths; image representation selection and
view drop validation; menu width metrics and ruler marker action popup; and
print settings in-place validation with PDF/printer range checks. New fixtures
compile and cross-link against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Seventh polish and audit batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`8cf9557bbafbf6a60d12b9c225ea3ff7d315b655b31fd731c3852b10cd4f156f`.
It was rebuilt with the PureDarwin 26.5 SDK; all 13 host-window C checks,
build smoke test, and ABI baseline regression pass. The 403-method raw
comparison remains 403/403 matching Tahoe encodings with 31/31 matching memory
layouts and 27 exact ivar-type matches
(`temp/abi-pass-batch16-raw/comparison.json`). The desktop import audit reports
Finder 72 direct exports and 7 via the inspected UIFoundation reexport, zero
absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch16-desktop.tsv`). The method-name audit finds 549 shared
`__objc_methname` strings in Finder and 152 in Dock
(`temp/abi-pass-batch16-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch16-lookups/evidence.tsv`). These remain static checks.

This polish/audit batch hardened alerts, toolbars, accessibility children/hit
ordering, grid duplicate-view insertion, table cell highlighting, menu
shortcut glyphs/separator copies, animation frame-rate/thread state, search
scope consistency, document presentation/error reporting, workspace nil
selection, print dictionary sanitization, layer clipping via `clipsToBounds`,
native color-space fill/stroke/alpha preservation, graphics compositing
mapping, ruler thickness validation and per-marker accessibility menu,
status-item custom-view restoration, drawer/split cleanup, event finite/range
validation, and collection/browser selection/layout fallbacks. New tests
cross-link against this exact binary.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Eighth gap-closure batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`fb688070c793470e6fa4e45ff747c1951a98591e88867abdb0b4f31d9f0bff36`.
It was rebuilt with the PureDarwin 26.5 SDK and target-compatible reexports:
UIFoundation plus the cached Tahoe CollectionViewCore
(`APPKIT_COLLECTIONVIEWCORE_DYLIB` / `temp/extracted/CollectionViewCore`).
The UIFoundation and CollectionViewCore reexport verifiers both pass; the
13-check host-window C suite, build smoke test, and ABI baseline regression
pass. The 403-method raw comparison remains 403/403 matching Tahoe encodings
with 31/31 matching memory layouts and 27 exact ivar-type matches
(`temp/abi-pass-batch17-raw/comparison.json`). The desktop import audit reports
Finder 72 direct exports and 7 via the inspected UIFoundation reexport, zero
absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch17-desktop.tsv`). The method-name audit finds 558 shared
`__objc_methname` strings in Finder and 154 in Dock
(`temp/abi-pass-batch17-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch17-lookups/evidence.tsv`). These remain static checks.

This batch adds CollectionViewCore reexport build/verification support,
Finder-facing public `NSAffineTransform` AppKit additions and `NSShadow`
declaration (the latter resolving from the reexported UIFoundation image),
multi-display titlebar/frame/traffic-light chrome, deferred modal alert
callbacks, grid custom placement constraint precedence, level-indicator
provider style probes/rating geometry, NSEvent safe pressure fallback,
recent-search autosave, status-bar display/cell metrics, NSImage
lockFocus/raster reps, popover style palettes/arrow fitting, retained color
pattern strokes, structured text-field bezel material, guarded workspace
Finder/AppleScript and trash fallbacks, tab segment metrics/easing, view
reparenting lifecycle fixtures, dyld cache/AppKit metadata extraction tooling
and evidence (`AppKit/docs/appkit-dyld-metadata.md`), and collection-view
geometry-driven keyboard navigation. Remaining explicit TODO markers are
limited to unavailable private/WindowServer APIs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Ninth deepening batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`d978337ac3f6407a137f9a692aaeb455c50733f563c0707d14ac5b6cfab745`.
It rebuilds cleanly with the PureDarwin 26.5 SDK, UIFoundation reexport, and
the cached Tahoe CollectionViewCore reexport; both reexport verifiers, the
13-check host-window C suite, the build smoke test, and the ABI baseline test
pass. The 403-method raw comparison remains 403/403 matching Tahoe encodings
with 31/31 matching memory layouts and 28 exact ivar-type matches
(`temp/abi-pass-batch18-raw/comparison.json`). `NSScreen._state` now uses an
oversized `_BitInt(2432)` so clang emits Tahoe's empty encoding while keeping
the measured 304-byte extent and offset 0x8; only the three Swift-style
glass/background extension classes keep Tahoe's empty/`?` encodings. The
desktop import audit reports Finder 72 direct exports and 7 via the inspected
UIFoundation reexport, zero absent, and Dock zero AppKit name overlaps
(`temp/abi-pass-batch18-desktop.tsv`). The method-name audit finds 558 shared
`__objc_methname` strings in Finder and 154 in Dock
(`temp/abi-pass-batch18-selector-names.tsv`); lookup inventories remain Finder
3 import/6 literal candidates and Dock 2/4
(`temp/abi-pass-batch18-lookups/evidence.tsv`). These remain static checks.

This batch adds PDF-backed NSImage vector representations and lockFocus size
guards, verified Tahoe private-selector lookups for popover/tab/level
indicator/pasteboard (removing guessed service shims), backing-scale-quantized
window chrome, shared NSGridView track constraints, attributed NSAlert text
layout plus NSTextField attributed-string storage/drawing, toolbar group
key-view links and overflow entries, accessibility cycle guards, dirty-subtree
NSView window redraw, collection incremental-insert snapshot/reuse fixes,
NSBrowser selection-path synchronization, color archive components/alpha
equality, standardized graphics rects and Bezier style copies, print page
format/printer binding and progress-panel cleanup, responder undo-manager
cycle safety, table/outline drag coordinate fixes and single resize-delegate
negotiation, scroll-view inset/keyboard fixes, and an objc-list Rust
parity/benchmark note.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Tenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`6aba8259db695bdfb2d68bab7e0da92cbb13c7afb4260232e497d735803ebbb5`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; the reexport verifiers, 13-check host-window
suite, smoke test, and ABI baseline test pass. The 403-method raw comparison
remains 403/403 matching Tahoe encodings with 31/31 memory layouts and 28 exact
ivar-type matches (`temp/abi-pass-batch19-raw/comparison.json`). Desktop
imports remain Finder 72 direct + 7 reexported and Dock 0 overlaps
(`temp/abi-pass-batch19-desktop.tsv`); selector-name audits now find Finder 561
and Dock 154 shared strings (`temp/abi-pass-batch19-selector-names.tsv`);
lookup inventories remain Finder 3 import/6 literal and Dock 2/4 candidates
plus new unresolved call-site rows (`temp/abi-pass-batch19-lookups/`).

This batch adds measured-layout `NSDocument`, `NSTextView`, and `NSButtonCell`
implementations wired into the framework and fixtures; NSDocumentController
document registration/type helpers and validation; WindowServer v1 metadata
gating with explicit zeroed phases and tests (the server `ws_event` ABI still
lacks gesture/momentum fields); menu validation/open-close callbacks; window
backing-scale notifications; status-bar screen relayout/double-action; animated
collection updates with deferred reuse; table cell-view reuse pooling;
NSView dirty-rect merging and backing-property propagation; responder gesture
forwarding and windows-menu refresh; class-keyed image caches; CMYK
CoreGraphics conversion and finite guards; print paper fallback/secure
archiving; controller/index/window-title fixes; popover edge placement and
save-panel disclosure state; and the deterministic Finder/Dock dynamic
call-site audit plus `AppKit/docs/desktop-dynamic-lookups.md`. Rust/Python
objc-list parity and benchmark results are recorded in
`tools/objc-list-rs/PARITY-BENCHMARK.md`.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Eleventh implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`62077625f16c204801a8e3f1dcbd9a1b6e46faf688e6b9163fc8fa74577825c1`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; both reexport verifiers, the host-window C
suite, smoke test, ABI baseline, desktop-lookup tests, and progress checks
pass. The raw comparison remains 403/403 matching encodings, 31/31 memory
layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch20-raw/comparison.json`). Removing the duplicate NSFont
class moves that symbol to the UIFoundation reexport: Finder now has 71 direct
exports and 8 via reexport, zero absent; Dock remains zero AppKit overlaps
(`temp/abi-pass-batch20-desktop.tsv`). Selector-name audits find 564 Finder and
156 Dock shared strings (`temp/abi-pass-batch20-selector-names.tsv`); lookup
inventories plus decoded call-site rows are in
`temp/abi-pass-batch20-lookups/` (54 resolved Finder records, 14 Dock records;
see `AppKit/docs/desktop-dynamic-lookups.md`).

This batch adds measured-layout `NSNib`/connector, `NSStoryboard`/scene/segue,
`NSTrackingArea`, `NSSpellChecker`, `NSSharingService`/picker/toolbar-item,
`NSPersistentDocument`, `NSPathComponentCell`, and `NSViewAnimation` classes;
removes AppKit's duplicate `NSFont` definition and enforces UIFoundation
ownership (`AppKit/docs/nsfont-reexport.md`); adds bitmap context creation and
Bezier arcs; deepens text controls/IME, table row state, button-cell drawing,
dynamic menus, workspace operations, color panels/lists/wells, multi-page PDF
printing, scrolling magnification/arrows, and responder/application hardening;
and resolves bounded CFString lookup literals near Finder/Dock dynamic-call
sites. remaining TODO markers cover native service/backend gaps, runtime
cursor integration, full compiled storyboard decode, and graphics geometry.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Twelfth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`19ca5826d25cce54f54204d56d02f3cfd3e972bb350a8444664af9678228a742`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), and progress
checks pass. The raw comparison remains 403/403 encodings, 31/31 memory
layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch21-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch21-desktop.tsv`); selector audits find 576 Finder and 164
Dock shared strings (`temp/abi-pass-batch21-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 8 direct and 17 absent, with
`NSImageSymbolConfiguration`, `NSWorkspaceOpenConfiguration`, and `_NSSolarium`
among missing classes (`temp/abi-pass-batch21-lookups/`).

This batch adds measured-layout NSAppearance, image-rep/bitmap-context,
gesture-recognizer, collection-layout/flow/grid/item, bindings-controller,
Touch Bar, token/secure/search-field-cell, rule/predicate-editor, OpenGL,
haptic/alignment-feedback, text-checking/input-context, color-picker/sampler,
and view-animation classes; deepens NSTextView inset drawing and key handling,
save/open panels, font manager/panel, cursor/image-view drag support, scroll
magnification/rulers/actions, table delegate drag validation, and application
window-menu/event flow; and adds repository-aware desktop resolution coverage
reporting. Remaining TODO markers cover native rendering/service backends,
thresholds/geometry, and full editor implementations.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Thirteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`e2c06c680b854f5def1d68d232c49ae1b849e3f8eeddbc1d2352cce89e87cfab`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
tests, and progress checks pass. The raw comparison remains 403/403 encodings,
31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch22-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch22-desktop.tsv`); selector audits find 590 Finder and 168
Dock shared strings (`temp/abi-pass-batch22-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 8 direct and 17 absent, with
`NSImageSymbolConfiguration`, `NSWorkspaceOpenConfiguration`, and `_NSSolarium`
among missing classes (`temp/abi-pass-batch22-lookups/`).

This batch adds measured-layout NSGradient, NSScrubber/layout/item-view,
NSDatePicker/Cell, control-cell (combo/form/popup/segmented/stepper/status/path/
image), NSLayoutGuide, NSSwitch/NSComboButton/NSMenuItemBadge/NSKeyboardShortcut/
NSLabelView, NSTabBar/Item/accessory-controller, NSPrinter/NSPrintPanel/NSPDF*,
NSSpeech*, NSDockTile/NSDraggingSession/NSFilePromise*/NSPasteControl, glass and
masking views, scene/application-extension, geometry/value, nib-connector/
segue-template, cloud-sharing, inspector/preferences/system-info/media-browser,
menu/toolbar helper, and accessibility custom-action/rotor/chooser/proxy classes;
completes NSView appearance inheritance/propagation; and adds table row
actions/diffable data sources, table rows/headers, and sharing-provider depth.
Remaining TODO markers cover native compositor/print/speech/extension/IPC
backends, detailed control rendering and tracking, and geometry edge cases.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Fourteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`4ebdf881933861bf453158d34e9829ac283f3bf7508fd5b31a34f32d348a927d`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
tests, and progress checks pass. The raw comparison remains 403/403 encodings,
31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch23-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch23-desktop.tsv`); selector audits find 599 Finder and 171
Dock shared strings (`temp/abi-pass-batch23-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 10 direct and 15 absent, with `_NSSolarium`
the only missing class name (`temp/abi-pass-batch23-lookups/`).

This batch adds measured-layout NSTextFinder/NSFindIndicator,
NSTreeController/NSTreeNode, tooltip/manager/panel/layout classes, NSTouch/
NSTouchDevice, NSFontCollection/NSMutableFontCollection,
NSImageSymbolConfiguration, NSWorkspaceOpenConfiguration/Authorization,
NSLevelIndicatorCell/NSProgressIndicatorConfiguration, titlebar accessory/view/
separator, NSWindowTab/NSWindowTabGroup/NSTearOffTabWindow, window restoration/
activation options, compression/segmented configuration items, slider accessory/
behavior, toolbar space/separator/badge/button/view/viewer classes, scroll
animation/edge-effect/pocket/scroller-imp classes, popover color well/frame/
animation and linear gradient views, text attachment cell family, text
encapsulation/placeholder/preview/token/autofill, writing-tools coordinator/
context/animation/underline/smart-reply, and nib custom object/view/resource/
class-swapper/window-template classes.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Fifteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`53c8a03bd63f1610f83f8d451dcd862f45fd1e0b60a18e14eced9453ae46990d`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
tests, and progress checks pass. The raw comparison remains 403/403 encodings,
31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch24-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch24-desktop.tsv`); selector audits find 612 Finder and 181
Dock shared strings (`temp/abi-pass-batch24-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 10 direct and 15 absent, with `_NSSolarium`
the only missing class name (`temp/abi-pass-batch24-lookups/`).

This batch adds measured-layout advanced collection layouts/diffable source,
color component/catalog/dynamic/gamut classes and pasteboard image properties,
local/remote panel internals and save-panel action, browser/nav internals,
input context/manager/server and IM candidate classes, Touch Bar item tree/
views/transposers/color pickers and item extras, undo text and insertion/
completion helpers, theme/frame/focus classes, services and status-item host
classes, alert/animation/Carbon compatibility, drag/event/mouse trackers,
corner/geometry/tint/view-hosting types, preference/defaults/theme wrappers,
movie/image-source/ATSU/autounbinder assets, surface/scrubber-overlay/function
row views, document titlebar/transitions/drawer/move/progress classes, and
HMD/suggestion/badge/popover helpers. Some panel internals and private backend
paths remain explicitly marked with TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Sixteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`231107fc5ac2e57bb47cc588791fff87cd7a4e155b841fd52ad2c47e1b32d733`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
tests (19), and progress checks pass. The raw comparison remains 403/403 encodings,
31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch25-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch25-desktop.tsv`); selector audits find 620 Finder and 183
Dock shared strings (`temp/abi-pass-batch25-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`_NSSolarium` is now a direct export)
(`temp/abi-pass-batch25-lookups/`). All 667 exported reference AppKit class
symbols are present.

This batch adds private collection-layout dimension/item/group/section/
supplementary classes, diffable internal snapshot/state/updater/configuration
classes, text formatting controller/component/descriptor/style and placeholder
attachment, date-picker overlay/subfield/field-element plus input-alignment,
inspector, and desktop-icon helpers, private toolbar item cells/views/space/
separator, theme widget/cell and Touch Bar item/slider views, browser
column/scroll/table internals, menu services entry/filter/context and
candidate/sharing helpers, scrolling velocity/momentum/filter/score classes,
CG event/context, display-operation, layout-hosting and focus classes, private
window projection/glass/material/platter/WTUI effect classes, Swift-named
AppKit classes with exact runtime identifiers, quick-action/validator/provider/
persistent-UI/collation/transform classes, and remaining public/private classes
including `_NSSolarium`, `NSSecureTextView`, `NSConcretePrintOperation`,
font-provider, OSP defaults, splitter, tab provider, heartbeat, and
window-sharing button. A correct local `NSLayoutManager.h` replaces the
staged header's untyped delegate declaration. Private native rendering and
backend behavior remain marked with TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Seventeenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`7e4cf856ec97dc2fb00c80e3e7be2c6a4b82a818fe0ed12c03c476c27364107c`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch26-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch26-desktop.tsv`); selector audits find 620 Finder and 183
Dock shared strings (`temp/abi-pass-batch26-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch26-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch resolves broad TODO paths and behavior gaps: NSView cursor
rectangles plus clipped/alpha drawing, NSWindow mouse-down first-responder
routing, gesture timers/click/movement/velocity/pressure handling, date-picker
overlay panels/masks/positioning, text finder regex/pasteboard/indicator and
highlight handling, planar bitmap/EPS/PICT/movie image reps, geometry/view-host
layer hosting and surface synchronization, OpenGL pixel-format attribute
retention/rebuild/archive, tree-controller lazy children/KVO/reconciliation/
selection remapping, Touch Bar ancestor/layout/overlay/view synchronization,
indicator tick/tracking drawing, document save-as/autosaves and tab-bar drag/
overflow/segue transitions, secure-text/OSP/persistent-UI/quick-action paths,
scene extension fallbacks and scrubber reuse/alignment/accessibility, Swift
named animation/coding and font-provider drawing, alert field construction and
presentation, panel validation/custom action, table row actions and collection
drag cleanup, color/font panel synchronization, and print operation/panel/PDF
handling. Remaining backend-specific behavior is marked with TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Eighteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`48d34754e78fcabab6857b03173c927118e060771b8e8c5e1923ad7ce3a76b22`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch27-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch27-desktop.tsv`); selector audits find 620 Finder and 184
Dock shared strings (`temp/abi-pass-batch27-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch27-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch advances gestures/touch pinch-rotation-pressure paths, surface and
view-host safe synchronization, date-picker overlay direction/attachment and
formatter ordering, geometry/screen invalid-input fallbacks, Swift-named
rendering/coding and font-provider symbol selection, diffable granular
insert/delete/move updates and table/collection application, print/PDF panel
fallbacks, persistent-UI/quick-action provider paths, layout-guide queries and
grid invalidation, key-binding dictionary/matching/dispatch, cached image
backing and movie fallbacks, alert presentation/response handling, input
alignment sessions, token text views and formatting descriptors, scroller-imp
pair presentation/drawing fallbacks, dragging providers/event normalization,
HMD link/session invalidation, scene/tab synchronization, font-collection Core
Text matching, and first-window responder event-hook selectors. Backend
integrations still unavailable in this workspace remain marked with TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Nineteenth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`4b0c1dea40c9f41b0bf1d9f48f618fed6b36b6f47bf5ba41211a3cf0ef255882`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch28-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch28-desktop.tsv`); selector audits find 622 Finder and 185
Dock shared strings (`temp/abi-pass-batch28-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch28-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch continues first-window geometry/view conversions, surface and
OpenGL view/layer/context behavior, Swift-named archive handling and provider
paths, storyboard/nib validation, inspector/scrubber extras, Touch Bar layout/
item/transposer/platter behavior, WTUI/writing-tools coordination, transition/
theme/heartbeat/snapping paths, services/browser selection, picker/indicator/
secure cells, printer/PPD parsing, HMD lifecycle, Dock/Workspace fallbacks,
window chrome/restoration, undo/text storage, tooltip tracking/measurement,
toolbar sizing/key-view/badge/poof fallbacks, menu-item viewer/cell drawing,
scene hosting/session lifecycle, and tracking/ATSU/touch-device behavior.
Backend services unavailable in this workspace remain documented as TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Twentieth implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`bb937f1fc4320957eacef4032db10e396b8d0a5b2032ab30c4d96dadb3acee5d`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch29-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch29-desktop.tsv`); selector audits find 623 Finder and 185
Dock shared strings (`temp/abi-pass-batch29-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch29-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch completes accessibility utilities/AX wrapping/remote elements,
appearance/vibrancy/masking/luma/privacy fallbacks, control-cell and pasteboard
paths, text placeholder/insertion/completion/autofill behavior, preferences
modal sessions, panel/nav/info/move fallbacks, sharing service/provider/picker
eligibility, scroll-pocket/rect-set/mouse-tracking behavior, menu/status/Carbon
fallback documentation, Touch Bar item state, file-promise/input/media and
inspector fallbacks, defaults/ATSU/HMD/OpenGL safe paths, window/document/
titlebar TODOs, coordinate-space/table/collection layout fallbacks, color/
gamut/image fallbacks, persistent/storyboard/nib validation, services
qualification, surface/scene/function-row paths, toolbar/scrubber/diffable/
Swift/writing-tools remaining paths, and browser/autounbinder/cursor/OpenGL
fallbacks. Backend services unavailable here remain documented as TODOs.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Twenty-first implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`6af01b223bf80794b63bf9518ddd9f91bc6391c1b4de9b79758db3d98ba479d8`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch30-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch30-desktop.tsv`); selector audits find 623 Finder and 185
Dock shared strings (`temp/abi-pass-batch30-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch30-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch resolves residual TODO paths across accessibility, appearance views,
colors/images, button/path/popup/segment/stepper/pasteboard controls, text
checking/formatting/preview/tokens/Touch Bar forwarding, controllers and
rule-editor editability, panels/nav/cloud/info fallbacks, sharing/services
local dispatch, pointer/scroll/filter validation, menu/status/recent items,
document/titlebar extensions, window sharing/animation fallbacks, tabs/grid/
collection layout, surface/scene/extension/function-row paths, persistent/
storyboard/nib/custom-resource validation, HMD/picker/gesture fallbacks, and
toolbar/misc/PPD/defaults paths. Remaining TODOs are narrowed to unavailable
system services or unverified private contracts.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Twenty-second implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`f7f42466a41d0b739282ea6ec37d3cb2b4977538b2fa0ca62a3fecf2d63b5bbe`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch31-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch31-desktop.tsv`); selector audits find 627 Finder and 185
Dock shared strings (`temp/abi-pass-batch31-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch31-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch expands measured Tahoe selector coverage for first-window responder/
event hooks, menu item/cell/viewer behavior, control attributed values and
button factories, table column selection/geometry, color-space/list/picker
methods, image symbol/CI-rep methods, font-manager attribute/collection
methods, document/controller read/write/containment methods, pasteboard and
running-application state, and text-view/token-field delegate behavior. It also
resolves local service lookup/dispatch, alignment/pointer polling, HMD invalid
session drawables, custom-resource image loading, window transition completion
handling, and residual TODO documentation across accessibility, appearance,
tabs/text/layout, controls/PPD, and menu/toolbar classes. Remaining TODO
entries concern unavailable system/private backends or unverified contracts.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

### Twenty-third implementation batch (2026-12-31)

The exact target is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`bf7e4e7c2bd3f9c4b4a27957e59e824bfdcf6a1632aee8b069da6fef53e15574`.
It rebuilds with the PureDarwin 26.5 SDK, UIFoundation reexport, and cached
Tahoe CollectionViewCore reexport; reexport verifiers, host-window checks,
smoke test, ABI baseline, full Python tests (197, 57 skipped), Rust objc-list
and ABI tests, and progress checks pass. The raw comparison remains 403/403
encodings, 31/31 memory layouts, and 28 exact ivar-type matches
(`temp/abi-pass-batch32-raw/comparison.json`). Desktop imports remain Finder
71 direct + 8 reexport, zero absent, Dock zero overlaps
(`temp/abi-pass-batch32-desktop.tsv`); selector audits find 631 Finder and 185
Dock shared strings (`temp/abi-pass-batch32-selector-names.tsv`). The lookup
audit resolves 54 Finder and 14 Dock records; against this repository binary
the 25 distinct names classify as 11 direct and 14 absent, with no missing
class names (`temp/abi-pass-batch32-lookups/`). All 667 exported reference
AppKit class symbols remain present.

This batch expands Tahoe selector coverage across core view/window/application/
responder classes, collection-view layouts/items/updates, toolbar/search items,
Touch Bar items/views/controllers/layouts, events/touch/gestures/tracking,
split/tab/scroll/clip animations, panels/alerts/popovers/save-open-print/drawer
classes, animation contexts/transitions, table columns/headers/rows/outlines,
and combo/popup/segment/stepper/slider/switch/path controls. It also corrects
OpenGL pixel-format calls, adds process-local registered-service snapshots,
validates alignment/HMD/secure-input state, refines image symbol configuration
identity, and narrows remaining TODO entries to unavailable private services
or unverified contracts.

No VM was booted; runtime framework loading and first-window acceptance gates
remain open.

## Current compatibility build (2027-01-01)

The compatibility pass supersedes the historical snapshots above. Exact target:
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit` (SHA-256
`d00df095cb50ca63895c83343bef94baf1524dad0c4a4521ddab85ce2df925e9`).
The raw baseline remains 403/403 encodings and 31/31 layouts. The static app
matrix over 147 staged AppKit clients reports 3,075 import overlaps (2,823
direct, 252 via inspected reexports, zero missing), including Finder 79
overlaps (72 direct, 7 reexport), TextEdit 40 (28/12), Terminal 40 (33/7), and
TopBar 12 (9/3). See [`compatibility.md`](compatibility.md) for resource,
localization, appearance, image, archive, desktop-symbol, and release-scope
evidence; no guest VM was booted in this pass.
