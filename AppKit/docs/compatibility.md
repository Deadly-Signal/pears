# Compatibility slice

This pass implements the three "Compatibility" gates in
[`AppKit/progress.json`](../progress.json):

- `resources` — archives, images, localization, and appearance.
- `app-matrix` — run the static application compatibility matrix.
- `release` — verify the pinned public ABI and publish the supported scope.

Per the active task directive, no guest VM was booted in this pass. All
verification here is strict PureDarwin cross-compilation, fixture cross-linking
against the repository AppKit, host C tests, and static ABI/application audits.
The guest-runtime boundary is recorded at the end rather than claimed.

## Resources

### Archives, nibs, and storyboards

- `NSNib` now has bounded named/URL/data loading, localized bundle lookup,
  keyed-archive decoding, class-allowlisted unarchiving, decode-time bundle
  handling, nib/UI-item path registries, external-name-table instantiation,
  and secure coder round-trips while preserving its Tahoe ivar layout.
- Nib connectors (`NSNibOutletConnector`, `NSNibControlConnector`,
  `NSNibBindingConnector`, `NSNibAX*Connector`, `NSNibOutletCollectionConnector`,
  `NSNibAuxiliaryActionConnector`, `NSIBHelpConnector`,
  `NSIBUserDefinedRuntimeAttributesConnector`) establish and tear down outlets,
  actions, bindings, accessibility attributes, help links, and KVC runtime
  attributes with safe selector checks.
- `NSIBObjectData` implements object/name/oid/class table accessors, bounded
  object-valued map archives, legacy version-0 reads, object ID assignment,
  template instantiation, and top-level/connection setup; `NSClassSwapper`,
  `NSCustomObject`, and `NSCustomView` resolve archived custom classes.
- `NSStoryboard` reads bounded compiled metadata, instantiates scenes through
  nib archives/creators, tracks scene ownership, and resolves scenes, nibs,
  storyboard names, bundle ownership, and segue templates (show, modal,
  popover, sheet, embed) with close/dismiss/presentation fallbacks.

### Images and image views

- `NSImage` adds the Tahoe symbol factory family, bounded symbol caching, a
  deterministic local geometric symbol renderer when no CoreUI/SF Symbols
  provider exists, symbol metadata/configuration, symbol-configuration
  derivation, template/tint handling, focus variants, and recache. Named-image
  bundle, localization, @2x/@3x, and catalog-provider paths remain intact.
- `NSImageSymbolConfiguration` implements all public factories, text style
  lookup, scale/weight/point-size validation, rendering-style and color mode
  merging, configuration application, secure coding, equality/hash/description,
  and its eight-ivar Tahoe layout.
- `NSCustomResource` adds thread-local bundle search stacks, symbol catalog
  configuration/template/variable-value handling, sound and optional `CIImage`
  loading, awake-after-coding behavior, and complete coding.
- `NSImageCell` and `NSImageView` implement scaling, alignment, frame styles,
  symbol configuration, content/template tints, preferred dynamic range,
  size-to-fit, accessibility descriptions, coding, and appearance-safe
  drawing. `NSImageRep` retains raster/PDF/CI/multi-rep selection behavior.

### Localization

- `_NSLocalizedIndexedCollation` caches per-locale collations, produces
  locale-appropriate section titles (including non-Latin and extra-letter
  alphabets), maps titles/objects by folded leading characters with `#`
  fallback, and sorts stable locale-aware arrays through selector lookup.
- `NSColorList` localizes key names through bundle `.strings` tables, rejects
  oversized input, and preserves catalog/device/keyed-archive behavior.
- `NSUserInterfaceTheme` provides Aqua/Dark theme lookup, fallback chains,
  orientation spacing, symbolic constraint values, equality, and descriptions.

### Appearance

- `NSAppearance` adds secure coding, equality/hash, unique identifiers, tint
  accessors, semantic best-match selection, nested/exception-safe drawing
  scopes, cached Aqua/Dark/Vibrant/HighContrast factories, system test
  overrides, and Tahoe private metrics/accessors without changing its 0x70
  ivar layout.
- `NSColor` adds dynamic providers, appearance-aware semantic/system colors
  (labels, separators, accents, system colors, fills, window/control/text
  backgrounds), `colorNamed:`/`colorNamed:bundle:` list/system lookup,
  current-drawing-appearance component resolution, recursive-provider guards,
  and dynamic-name archive preservation.
- `NSVisualEffectView`, `NSGlassView`, `NSGlassEffectView`, and
  `NSGlassEffectContainerView` validate enums, follow window activity, key
  material/emphasis/darker state to effective appearance, code/decode state,
  and draw deterministic material fallbacks while preserving ivar layouts.
- `NSView` now exposes and posts frame/bounds change notifications;
  `NSTableView` posts selection-change notifications.

## Desktop compatibility symbols

The exact-binary audit against the staged pearOS AppKit identified 25
reference symbols used by staged applications but missing from the repository
framework/reexport closure. This pass adds them:

- Window/screen adapters: `OpenWindowDisplay`, `OpenWindowIsOrdered`,
  `OpenScreenWidth`, `OpenScreenHeight` (thin wrappers over `NSWindow` and
  `NSScreen`).
- `NSBeep` (lazy `AudioServicesPlayAlertSound`, `NSSound`, terminal fallback).
- Font weights: `NSFontWeightUltraLight`, `Thin`, `Light`, `Bold`, `Heavy`,
  `Black`, and `NSFontWeightTrait` (`NSCTFontWeightTrait`).
- Pasteboard types: `NSPasteboardTypeString`, `RTF`, `RTFD`, `PNG`, plus
  HTML/PDF/TIFF/URL/Color/Font/Ruler/Sound/selection/finder/tabular extras.
- Notifications/keys: `NSViewFrameDidChangeNotification`,
  `NSViewBoundsDidChangeNotification`,
  `NSTableViewSelectionDidChangeNotification`,
  `NSTableViewSelectionIsChangingNotification`, `NSOptionsKey`,
  `NSObservedObjectKey`, `NSObservedKeyPathKey`.
- Image/collection/accessibility: `NSImageNameApplicationIcon`,
  `NSImageNameCaution`, `NSImageNameNetwork`,
  `NSCollectionElementKindSectionHeader`, `SectionFooter`,
  `NSAccessibilitySystemDialogSubrole` (`AXSystemDialog`), and
  `NSUpdateDynamicServices()`.

## Application compatibility matrix

The new deterministic static audit is:

```sh
PEAROS_ROOT=/path/to/pearOS-XNU-Edition \
APPKIT_APP_MATRIX_OUT=temp/app-matrix \
  AppKit/scripts/audit-app-matrix.sh
```

It intersects every staged Mach-O application import with the staged AppKit
export trie and classifies each name against the exact repository-built AppKit
binary and its inspected reexport closure.

Exact target artifact: `AppKit/build/responder/AppKit.framework/Versions/C/AppKit`
(SHA-256 `d00df095cb50ca63895c83343bef94baf1524dad0c4a4521ddab85ce2df925e9`).
Staged reference AppKit SHA-256:
`03a194b16d1a81c1020bbc658507b91054dbb176098b26618e407a5b8c9c048f`.

| Metric | Result |
|---|---:|
| Apps with AppKit imports | 147 |
| AppKit import overlaps | 3,075 |
| Direct exports | 2,823 |
| Via inspected reexports | 252 |
| Missing | 0 |

Role applications (overlaps / direct / reexported / missing):

| App | Result | Binary SHA-256 |
|---|---|---|
| Finder | 79 / 72 / 7 / 0 | `f8215672…fa09c7` |
| TextEdit | 40 / 28 / 12 / 0 | `1dd827b9…4d5343` |
| Terminal | 40 / 33 / 7 / 0 | `08371c44…3de89a` |
| TopBar | 12 / 9 / 3 / 0 | `8a0beca4…561f5` |
| Dock | 0 AppKit imports | `09ecadaf…88ab5` |

The Finder/Dock dynamic lookup audit against the same binary resolves 25
distinct names: 11 AppKit-owned names are direct exports; the 14 absent names
belong to QuartzCore (`CABackdropLayer`, `CAFilter`, `CASDFElementLayer`,
`CASDFLayer`), CoreUI (`CUICatalog`), IconServices (`IS*`), QuickLook,
UniformTypeIdentifiers, Finder's own `FCBrowser`, or a selector string. None
are missing AppKit class exports. This is static link-surface evidence; it does
not prove binding, selector behavior, or successful app launch.

## Release ABI verification

- Pinned Tahoe baseline: `tests/test_appkit_abi_baseline.py` passed against
  the exact binary above (`403/403` raw method encodings, `31/31` class memory
  layouts; 28/31 exact ivar type encodings with the four documented
  opaque/reserved classes).
- The build cross-linked 11 new compatibility fixtures: `desktop_compat_symbols`,
  `nsappearance_compat`, `nscolor_dynamic_system`, `nsib_storyboard_archive`,
  `nsimage_symbol_resource`, `nsimagesymbolconfiguration_compat`,
  `nsimageview_symbol_appearance`, `nslocalizedindexedcollation_compat`,
  `nsnib_archive_roundtrip`, `nstheme_colorlist_localization`, and
  `nsvisualeffect_appearance_material`.
- Existing host suites pass: `test-window-host.sh` (all window/responder/
  transport/geometry/draw checks) and `test-controls-documents-host.sh`
  (drag state and pasteboard service roundtrip/480-update lock test).
- Supported scope: the classes, constants, notifications, and C entry points
  listed above plus the previously implemented first-window/controls/documents
  surfaces. Missing public Tahoe API outside that selected scope remains
  tracked by the ABI/export inventory; no unsupported class is claimed here.
- Verification commands:
  `AppKit/scripts/audit-app-matrix.sh`, `AppKit/scripts/build-responder.sh`,
  `AppKit/scripts/test-window-host.sh`,
  `AppKit/scripts/test-controls-documents-host.sh`, and
  `tests.test_appkit_abi_baseline`.

## Remaining boundaries

- No guest VM was booted; guest runtime loading, visible desktop interaction,
  and the application matrix run in a pearOS guest remain unverified in this
  pass.
- The local build still uses the cached Tahoe UIFoundation/CollectionViewCore
  inputs only as link-time reexports; open implementations remain separate
  work.
- CoreUI `.car` artwork, full SF Symbols shaping, CLDR/ICU localization
  tailoring, localization bundle `.car` colors, and WindowServer backdrop
  sampling remain deterministic fallbacks with source TODOs.
