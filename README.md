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
| AppKit source | 141,093 lines across `.c`, `.h`, and `.m` files (tests and build output excluded; counted with `AppKit/scripts/count-loc.py`) |
| Rust objc-list port | `██████████` ~95% (schema 9 JSONL, Objective-C/Swift decoders and byte-preserving metadata verified; Python remains the reference) |

<!-- appkit-progress:start -->

| AppKit milestone | Verified gates | Next gate |
|---|---|---|
| Project setup | `██████████` 100% (3/3) | Complete |
| ABI and first window | `██████████` 100% (5/5) | Complete |
| Controls and documents | `██████████` 100% (3/3) | Complete |
| Compatibility | `██████████` 100% (3/3) | Complete |

<!-- appkit-progress:end -->

The current raw selector manifest covers 403 methods. The exact latest
repository framework cross-build matches all 403 selected Tahoe method
encodings and preserves the measured memory layout of all 31 inventoried
classes; 28 classes also match their ivar type encodings exactly. The remaining
type differences are opaque/reserved ivars in `NSBackgroundExtensionView`,
`NSGlassEffectContainerView`, and `NSGlassEffectView` (Tahoe exposes
Swift-style empty/`?` encodings there). Against that same built binary,
Finder has 72 direct AppKit exports, seven through the inspected UIFoundation
reexport, and zero missing names; Dock has no AppKit name overlap. The static
[`application compatibility matrix`](AppKit/docs/compatibility.md) audits 147
staged AppKit clients (3,075 import overlaps: 2,823 direct, 252 via inspected
reexports, zero missing), including Finder, TextEdit, Terminal, and TopBar.
Static
method-name audits find 631 shared strings in Finder and 185 in Dock, while
dynamic-lookup inventories record only unverified import/literal candidates.
The call-site pass decodes bounded CFString literals near
`NSClassFromString`/`sel_registerName` sites and classifies names statically
(54 resolved Finder records and 14 Dock records; 25 distinct names, 11 direct
and 14 absent from the repository surface; all 667 exported reference AppKit
class symbols are present; `AppKit/docs/desktop-dynamic-lookups.md`).
Exact paths, SHA-256 values, static reports, and evidence limits are recorded
in `AppKit/docs/first-window-abi.md` and `AppKit/docs/compatibility.md`. The
repository framework now loads in a
pearOS guest with the test-only UIFoundation/CollectionViewCore shims, shows a
drawn window, receives a key event, and closes; see the guest run in
`AppKit/docs/overlay-first-window.md`. Real UIFoundation/CollectionViewCore
implementations and guest desktop runtime behavior remain open.

Selected fixtures for controls, menus, images, boxes, color spaces, scrolling,
toolbars, split and tab views, text, workspace, browsers, panels, progress,
path controls, animation, and other AppKit classes cross-link. The smoke
fixture guest-ran with the test-only shims; full desktop interaction and the
remaining fixtures have not been guest-run. Static ABI/export checks and the
shim guest run are recorded separately. The controls and documents pass adds
19 compile/linked fixtures and passing host drag/pasteboard tests; see
[`AppKit/docs/controls-documents.md`](AppKit/docs/controls-documents.md) for
the current limits and guest-runtime boundary. The compatibility pass adds 11
resources/appearance/localization/archive fixtures, 25 missing desktop symbols,
and the static application matrix; see
[`AppKit/docs/compatibility.md`](AppKit/docs/compatibility.md) for hashes,
supported scope, and the no-guest verification boundary.

Window display and key-driven redraw were verified in a pearOS guest with the
test-only shims; the first-window
lifecycle dispatches key/main/move/resize/screen/miniaturize notifications
and delegates, routes WindowServer focus events without stealing focus back from
another application, supports titlebar dragging and double-click zoom, and
uploads image-backed cursor pixels and hotspots through WindowServer's
registered-cursor wire. Host tests still cover the fake-server adapters; see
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
# Build the disposable guest ISO that swaps in our AppKit with test shims.
PEAROS_ROOT=<pearOS-XNU-Edition> PEAROS_DARWIN_SDK=<PureDarwin-OSS-SDK> ./AppKit/scripts/package-shim-iso.sh
# Run portable controls/documents host kernels.
./AppKit/scripts/test-controls-documents-host.sh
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
