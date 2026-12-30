# pears

Clean-room reimplementation of macOS 26 (Tahoe) AppKit and supporting OS
services for pearOS, targeting x86-64. Goal of reaching 100% completion of the AppKit.

## Layout

| Path | Purpose |
|------|---------|
| `AppKit/` | AppKit reimplementation (MIT) |
| `docs/` | Component notes and reverse-engineering findings |
| `scripts/` | ipsw-based extraction/header helpers |
| `tools/dsc-extract/` | Lightweight C++23 dyld shared cache extractor (fallback, MIT) |
| `tools/objc-list/` | Inspect tagged Objective-C relative list-of-lists |
| `tools/objc-list-rs/` | In-progress native Rust port; Python remains the reference |
| `tools/appkit-progress/` | Rust CLI, live TUI, and generated AppKit milestone status |
| `tools/appkit-abi/` | First-window raw Objective-C, export and fixture-import checks |
| `tests/` | Host sanity tests |
| `osfile/` | Cached Apple image (`os.dmg`, APFS) — never committed |
| `temp/` | Build/tool cache, mounted image, extracted files — never committed |

## Progress

| Component | Status |
|-----------|--------|
| Image extraction tooling | `██████████` 100% (apfs-fuse mount + dsc-extract verified) |
| AppKit extraction | `██████████` 100% (standalone Mach-O verified with llvm + borer) |
| Objective-C metadata | `██████████` 100% static coverage of the Tahoe 25G229 x86-64h cache (3,066,932 root slot visits, 169,272 literals, 299,238,390 backing-pool bytes, all 23,643 residual Swift gaps validated; [scope and evidence](docs/objc-metadata-completeness.md)) |
| Tahoe 25G229 data/date literals | `██████████` 100% of 651 data objects and one date verified against cache storage |
| Tahoe AppKit collection literals | `██████████` 100% of 336 observed array and dictionary pointer vectors decoded |
| Tahoe AppKit number literals | `██████████` 100% of 550 observed integer, double and float records decoded |
| AppKit framework | [Milestone status and implementation plan](AppKit/docs/plan.md) |
| AppKit source | 24,113 lines across `.c`, `.h`, and `.m` files (tests excluded) |
| Rust objc-list port | `██████████` ~95% (schema 9 JSONL, Objective-C/Swift decoders and byte-preserving metadata verified; Python remains the reference) |

<!-- appkit-progress:start -->

| AppKit milestone | Verified gates | Next gate |
|---|---|---|
| Project setup | `██████████` 100% (3/3) | Complete |
| ABI and first window | `████░░░░░░` 40% (2/5) | Pin first-slice exports and verify ABI compatibility |
| Controls and documents | `░░░░░░░░░░` 0% (0/3) | Keyboard focus, controls, and accessibility |
| Compatibility | `░░░░░░░░░░` 0% (0/3) | Archives, images, localization, and appearance |

<!-- appkit-progress:end -->

Current ABI work has a 306-selector raw method manifest. The last verified
framework binary and its 253-selector comparison predate the current modal,
event-phase, box-rendering, hierarchy-transfer, and path-control changes; its
exact path, SHA-256, static comparison, and desktop import report are recorded
in `AppKit/docs/first-window-abi.md`. Those pending source changes have Tahoe
static evidence but need a fresh framework build, raw-method comparison, and
desktop import refresh before they can count as runtime compatibility. The
available PureDarwin stage is not a complete SDK; the combined build stops in
external header resolution before compiling AppKit sources. The
last exact-binary Finder audit reports 71 direct, 8 through the inspected
UIFoundation reexport, and 0 missing. NSButton and NSTextField draw text;
NSPathControl draws, hit-tests, dispatches path actions, and validates drag
destinations; NSMenu guards item actions and tracks logical popup state;
NSColorPanel provides a selectable grid and synchronizes active wells;
NSViewController models containment; and NSToolbar asks its delegate for
items and validates targets. NSWindow models sheets, titlebar button actions,
miniaturize/zoom toggles, and field-editor resignation; NSPanel applies its
key-only resign condition; NSOpenPanel and NSSavePanel enforce selection,
extension, and save-name sanitization policies; NSAlert routes its first three
responses; NSSearchField tracks recent queries; NSProgressIndicator observes
NSProgress; NSAnimation schedules run-loop ticks and delegate callbacks; and
NSCursor keeps a nested push/pop stack. NSMenu resolves nil targets through the
responder chain; NSToolbar stores named customization state. NSImage
decodes bounded raster images,
NSScrollView routes wheel deltas through its clip view, and NSApplication
queues and dispatches events. NSClipView now forwards wheel phases to its
scroll view. Current changes add scroll gesture phases,
NSBox border and title geometry, cycle-safe NSView reparenting, parent-sheet
teardown, NSApplication modal loops and sessions, NSAlert icon layout, and a
visible NSMenu popup with pointer highlighting and activation. It also adds
NSView tracking-rectangle callbacks, status-bar buttons, NSAlert style icon
defaults, and width-aware toolbar overflow. Newer unbuilt changes add measured
NSBox and NSAlert text, main-bundle NSImage lookup, active-sheet event routing,
pre-close field-editor resignation, live status-bar geometry, and tracking
enter/exit transport. The app and menu fixtures cover modal response
propagation, key restoration, and popup selection, but have not run in a valid
SDK build. These source changes have
not yet been included in a new cross-build. Existing cross-build
results still do not establish live presentation. Selected control, menu,
image, box, color-space, color-well,
Bezier-path, slider, text-field, scroll-view, toolbar, split-view,
tab-controller, drag-item, `NSText`, workspace, browser, open-panel, outline-view,
clip-view, progress, path, tab, cursor, window-controller, popover, stepper,
level-indicator, status-item, grid-view, stack-view, ruler-view, animation,
color-panel, font-panel, page-layout, print-operation, collection-view, and
page-controller fixtures cross-link.
These are static results only; no fixture has been guest-run, and visible
controls, menus, scrolling, and general image rendering remain incomplete.
See `AppKit/docs/first-window-abi.md`.

For the latest ten additional classes, measured Tahoe ivar names/offsets match
in 10/10 (`██████████`); 218/235 local selected method entries match schema-9
raw encodings (`█████████░`, 92.8%). These are declaration/layout checks, not
overall class completeness or runtime behavior. The first-window slice remains
253/253 in the refreshed selected slice. The latest Finder import name audit
is 71 direct, 8 reexported, 0 missing; the desktop and first-window acceptance
gates are still open.

The partial window has provisional mapped-bitmap and unflipped subview drawing;
host tests use fakes and live presentation remains unverified. See
`AppKit/docs/overlay-first-window.md` for current limitations.

The optional [ipsw](https://github.com/blacktop/ipsw) tool (MIT) is the
preferred extractor and header-dump tool (slide-info, subcaches, ObjC symbols,
Swift dumps, diffs). `scripts/extract-image.sh` and `scripts/dump-objc-headers.sh`
wrap it, with `dsc-extract` as a dependency-free fallback. Rust remains the
structured schema 9 inventory: ipsw emits text, omits some category-contributed
method lists, and has no JSONL output. See `docs/image-extraction.md`.

## Image

`osfile/os.dmg` is a raw APFS volume (`CheerSecurityFizz25G229.x86_64SystemCryptex`,
macOS 26.7 build 25G229). See `docs/image-extraction.md`.

## Tools

```sh
# Preferred: ipsw extraction and headers (falls back to dsc_extract)
./scripts/extract-image.sh <cache-main> <install-path> <output>
./scripts/dump-objc-headers.sh <cache-main> <install-path> <output-dir>
# Generate the first-window ABI inventory into an untracked cache directory.
./AppKit/scripts/inventory-first-window.sh <cache-main> <extracted-AppKit> temp/first-window
ipsw --no-color -V class-dump <cache-main> <install-path> --class '^NSApplication$' --re
ipsw dyld info --dylibs --json <cache-main>
./tools/dsc-extract/build.sh
cargo test --manifest-path tools/objc-list-rs/Cargo.toml
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- sections <extracted-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- pointer <cache-main> <hex-address>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- string <cache-main> <hex-address>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- inventory <extracted-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- inventory-json <extracted-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- methods <cache-main> [--raw] <hex-method-list-pointer>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- methods-many <cache-main> [--raw] <hex-pointer> <hex-pointer> [...]
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- properties <cache-main> <hex-list-pointer>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- protocol-refs <cache-main> <hex-list-pointer>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- protocol-graph <cache-main> <hex-protocol-address> [...]
# Null class pointers can carry an intended_class_target hint from local symbols.
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- categories <cache-main> <extracted-image> [--symbol-image <extracted-image>]...
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- <numbers|collections|data-literals|references> <cache-main> <extracted-image>
# Stream cache-resident literal values and vectors as JSON Lines.
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- cache-literals <cache-main>
# Audit literal vector target headers and referenced backing-pool ranges.
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- literal-audit <cache-main>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- objc-pool-audit <cache-main>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- <swift-context|swift-nominal|swift-extension|swift-anonymous|swift-generic|swift-stub> <cache-main> <hex-address>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- swift-symbolic <cache-main> <hex-address> [max-bytes]
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- swift-stubs <cache-main> <extracted-image> [--symbol-image <extracted-image>]...
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- <swift-stub-survey|header-images> <cache-main>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- objc-optimization <cache-main> [selector|class|protocol]
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- objc-runtime-sections <cache-main>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- objc-scoffs <rebased-libobjc>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- image-info <rebased-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- image-info-survey <cache-main>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- duplicate-classes <rebased-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- legacy-metadata <rebased-image>
# Includes section census; --semantic adds type, layout, and literal-header checks.
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- objc-coverage <cache-main> [--semantic]
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- initializers <rebased-image>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- initializer-survey <cache-main> [install-name]
./tools/dsc-extract/build/dsc_extract list <cache-main> [filter]
./tools/dsc-extract/build/dsc_extract extract <cache-main> <image-path> <output>
python3 tools/objc-list/inspect.py <cache-file> <tagged-pointer>
python3 tools/objc-list/inventory.py <extracted-image> [--class <name>]
python3 tools/objc-list/methods.py <cache-main> --image <extracted-image> --class <name>
python3 tools/objc-list/images.py <cache-main> [--index <number>]
python3 tools/objc-list/metadata.py <cache-main> --image <extracted-image> --class <name>
python3 tools/objc-list/categories.py <cache-main> --image <extracted-image> [--class <name>]
python3 tools/objc-list/unified.py <cache-main> --image <extracted-image> > <output.jsonl>
cargo run --release --manifest-path tools/objc-list-rs/Cargo.toml -- <cache-main> --image <extracted-image> > <output.jsonl>
python3 tools/objc-list/stub_survey.py <cache-main> > <survey.json>
python3 tools/objc-list/swift_generic.py <cache-main> <descriptor-vm-address>
```

## Tests

```sh
python3 tests/test_dsc_extract.py
python3 tests/test_objc_list.py
python3 tests/test_objc_inventory.py
python3 tests/test_objc_references.py
python3 tests/test_objc_methods.py
python3 tests/test_objc_images.py
python3 tests/test_objc_metadata.py
python3 tests/test_objc_type_encoding.py
python3 tests/test_objc_property_attributes.py
python3 tests/test_objc_categories.py
python3 tests/test_objc_unified.py
python3 tests/test_objc_stub.py
python3 tests/test_objc_stub_survey.py
python3 tests/test_swift_context.py
python3 tests/test_swift_generic.py
python3 tests/test_swift_symbolic.py
# Optional: set OBJC_TEST_CACHE and OBJC_TEST_IMAGE to Tahoe fixtures.
python3 -m unittest discover -s tests -p 'test_objc_ipsw_reference.py'
python3 -m unittest discover -s tests -p 'test_objc_pool_audit.py'
```
