# AppKit implementation plan

**Target:** macOS 26.7 Tahoe build `25G229`, x86-64h ABI, running on
pearOS XNU with an x86-64 Mach-O framework. The first release scope is
the AppKit API used by the selected pearOS apps. Pin the exact public
declarations, exports, and behavior per slice before claiming coverage.
Private SPI and Swift-only entry points are tracked separately when a
target app needs them.

## Sequence and exit tests

| Milestone | Build order and acceptance |
|---|---|
| Project setup | Cross-link the test-only Objective-C dylib with staged PureDarwin libobjc/libSystem. Inspect architecture, install name, dependencies, and class export on the host. |
| ABI and first window | Inventory exports, class and metaclass method types, ivar offsets, protocols, and dependencies for `NSApplication`, `NSResponder`, `NSWindow`, `NSView`, `NSEvent`, `NSGraphicsContext`, and the initial `NSColor` slice. Then load the versioned framework in pearOS and close the loop from application startup to drawing, click/key dispatch, and window close. |
| Controls and documents | Add `NSControl`/`NSButton`, menu and key routing, then text layout and editing through CoreText. Verify focus and accessibility, then document open/save, pasteboard, and drag/drop with guest fixtures. |
| Compatibility | Add resources, nibs/archives, localization, image and appearance behavior needed by target apps. Run a fixture app, TextEdit, and a menu-heavy pearOS app; publish supported and missing ABI entries with the release. |

The framework boundary is Objective-C/C on top of the open PureDarwin
Foundation, CoreGraphics, CoreText and QuartzCore stack. Route window,
input and compositor operations through narrow internal adapters to the
pearOS WindowServer/Skylight client, leaving class behavior testable
  without a server. Keep implementation files under `AppKit/src/` by feature,
public declarations under `AppKit/include/AppKit/`, and fixtures under
`AppKit/tests/`. Introduce an environment-controlled logging sink before
adding code paths that cross the runtime or server boundary.

Recent class slices include `NSGridView`, `NSStackView`, `NSRulerView`,
`NSAnimation`, `NSColorPanel`, `NSFontPanel`, `NSPageLayout`,
`NSPrintOperation`, `NSCollectionView`, and `NSPageController`, alongside the
first-window lifecycle, cursor upload, screen geometry, rendering, event,
controller, panel, toolbar, scroller, color-list, menu, and status-item
updates. Their Tahoe ivar names/offsets are checked against the exact linked
binary; several store model state without reproducing their AppKit layout
engine, panel UI, timers, printing, virtualization, or transition machinery.
Static coverage and remaining behavior are recorded separately in
[`first-window-abi.md`](first-window-abi.md); no fixture has been guest-run.

The controls and documents pass adds keyboard focus and full keyboard access,
control/button/range/choice/table/outline interaction, an AX* accessibility
bridge and view tree, CoreText `NSLayoutManager`/`NSTextContainer`, full
`NSTextView` editing/undo/paste, secure/token/combo text controls, safe
document saves/autosave/close review, document controller/open/save panels,
a locked cross-process pasteboard backend, drag/drop state and file-promise
handoff. See [`controls-documents.md`](controls-documents.md) for the fixture
and host-test evidence; guest runtime execution of these Objective-C fixtures
is still pending and is not claimed here.

The compatibility pass completes nib/storyboard/IB archives, symbol and
resource image loading, locale-aware indexed collation and localized color
lists, appearance-aware dynamic/system colors and themes, visual-effect/glass
material state, and 25 desktop compatibility symbols used by staged pearOS
apps. The deterministic app matrix covers 147 staged AppKit clients (3,075
import overlaps: 2,823 direct, 252 via inspected reexports, zero missing), and
the pinned ABI baseline matches 403/403 raw method encodings and 31/31 class
layouts. See [`compatibility.md`](compatibility.md) for exact artifact hashes,
fixes, supported scope, and the no-guest verification boundary.

An existing pearOS ISO has been exercised as a separate
[guest baseline](pearos-guest-baseline.md); it is not evidence that this
repository's framework loads. The [bootstrap overlay](overlay-first-window.md)
packages our identity object and original fixture with relinked sibling
AppKit objects, then verifies loading, drawing, key input, and programmatic
close in a pearOS guest. It is not a clean-room AppKit implementation.
The separate repository-owned responder slice is tested in a guest with the
system AppKit replaced; it cannot yet run the desktop or a window.
The partial framework includes initial `NSView` geometry, hierarchy and a
provisional window drawing path; guest verification remains outstanding.
`NSView.window` resolves through the root view's responder link. Replacing or
reparenting a content view clears the old root link; nested views inherit
ownership by walking their superview chain. The first-window fixture asserts
this relationship, but a fresh cross-build and guest run remain pending.
The first `NSWindow` slice calls the open pearOS WindowServer client through
a process-shared connection. It can request an undecorated, buffered server
window and order or release it; the adapter has host-side fake-server tests.
It is not yet an observed guest window, key-window implementation, renderer,
desktop or Tahoe-compatible window. Single-display screen-origin conversion
maps Cocoa rectangles to the server convention; decorations and multi-display
origins remain unsupported. `NSWindow frame` and `setFrameOrigin:` now update
the Cocoa frame and move an existing WindowServer window through the shared
backend contract. Host fakes verify coordinate forwarding and failed moves;
resizing is not included because it must replace the backing surface. The
`NSWindow` point and rect screen conversions translate through the window's
global frame origin and have host-tested reversible geometry. Live behavior is
unverified, and multi-display placement remains unsupported.
The application loop now polls server events and services Foundation timers
between polls; `NSApplication.isRunning` and idempotent `finishLaunching` are
implemented for the first-window lifecycle. First-responder transitions have
host-tested decision logic. Server focus, input delivery, and drawing remain
unverified live.
A host-tested `ws_client` provider uses the same connection for this
framework's windows and surfaces. It has not been exercised against a live
server. Host tests cover mapped pixel addressing, event routing and bitmap
draw/flush sequencing. The CoreGraphics bridge and application loop are only
cross-built. Subview traversal, flipped transforms and clipping have host fake
tests; live presentation remains necessary.
Mouse move/down/up/drag mapping and window-local y conversion also have
host-tested slices; live delivery remains unverified. View hit testing is
implemented but needs a runtime hierarchy test.
The `ipsw class-dump` Tahoe `NSView` output confirms `isFlipped` and the
point/rect conversion API. `NSView convertPoint:toView:` and
`convertPoint:fromView:` now map through frame/bounds and flipped orientations;
their coordinate kernel has host tests, while Objective-C hierarchy behavior is
cross-built only. Rect conversion maps all four corners; subview hit testing
walks front-to-back and window mouse-down captures the chosen receiver for
subsequent drag/up events. Cross-window conversion, Objective-C runtime
behavior, and live input remain unsupported or unverified.

The initial `NSColor` slice provides calibrated RGB/white construction,
immutable component access, a fixed light-palette subset and solid fill/stroke
context state, plus `NSRectFill`/`NSFrameRect`. Its selected class methods are
present in Tahoe's `NSColor` metadata and the fixture cross-builds. Dynamic
appearance, color spaces, catalog colors, patterns, compositing variants and
live drawing are not implemented.

`ipsw class-dump` locates Tahoe `NSFont` in UIFoundation, not AppKit, and
confirms `systemFontOfSize:` and `pointSize` there
(`AppKit/uifoundation-font-abi.json`). Do not add a duplicate
`NSFont` class to this framework. The build requires a target-compatible
UIFoundation dylib, reexports it, and cross-links a fixture that references
`NSFont systemFontOfSize:` through AppKit. The framework no longer compiles or
links `NSFont.m`, and `verify-uifoundation-reexport.sh` rejects any local
`NSFont` class/metaclass definition (`AppKit/docs/nsfont-reexport.md`). Local
validation may point the reexport input at the cached Tahoe dylib under
`temp/`; that closed binary is never copied into the repository or guest. This
proves link metadata and class lookup routing only, not an open UIFoundation
implementation or runtime font behavior. Tahoe also reexports
CollectionViewCore; the build adds that reexport when a staged or cached
CollectionViewCore dylib is available and otherwise keeps a guarded skip. The installed ld64.lld emits both
`LC_REEXPORT_DYLIB` and `LC_LOAD_DYLIB` for UIFoundation, even in a minimal
reexport link. `build-responder.sh` now removes only the duplicate regular
load with a checked, atomic x86_64 Mach-O command rewrite. It refuses malformed
or signed images, requires exactly one reexport, and leaves an already-clean
image unchanged. `test-macho-loadcmd-fix.sh` checks the rewrite, idempotence,
malformed-input rejection, and signed-image rejection on host fixtures. The
local cache is Tahoe 26.7 while this framework targets 26.5, so ld64.lld warns
about that version mismatch; use a compatible open target input before
treating this as a release build.

The `ipsw` Tahoe dump also confirms `NSWindow title` and `setTitle:`. The
partial window stores a copied title string for ABI shape, but does not send
it to WindowServer or display title chrome. Cocoa window placement is converted
to the server's top-left screen origin using `ws_conn_screen`; multi-display
origins and decorations are not supported.

For desktop planning, `AppKit/scripts/audit-desktop-imports.sh` intersects
Dock and Finder undefined names with staged AppKit exports, then checks the
currently available repository framework build. The latest exact binary is
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`
(SHA-256 `d00df095cb50ca63895c83343bef94baf1524dad0c4a4521ddab85ce2df925e9`).
Against it, Finder has 72 direct exports, seven through the inspected
UIFoundation reexport, and zero absent names; Dock has no AppKit name overlap.
The static compatibility matrix covers 147 staged AppKit apps with 3,075
import overlaps (2,823 direct, 252 reexported, zero missing). The matching raw
selector report has 403/403 encodings, 31/31 memory layouts, and 28 exact
ivar-type matches. See [`compatibility.md`](compatibility.md) and
[`first-window-abi.md`](first-window-abi.md) for artifact hashes, remaining
type differences, and evidence limits. These are static checks, not
target binding or runtime results. Dock's staged executable does not directly
load AppKit. Name overlap does not inventory selectors or dynamic lookup and
does not demonstrate desktop compatibility.

Set `APPKIT_DESKTOP_IMPORT_REPORT=temp/desktop-imports.tsv` to write a
deterministic TSV with one row per overlapping app symbol and a `direct`,
`reexported`, or `missing` classification. This distinguishes declarations
provided by the partial AppKit image from names reached through its inspected
reexport closure, while preserving the console summary. Keep the report under
`temp/`; it is a local snapshot of the staged binaries, not a checked-in ABI
baseline.

The refreshed report resolves `NSAccessibilityGroupRole`,
`NSAccessibilityImageRole`, and both `NSAccessibilityElement` class symbols as
direct exports. `NSAccessibilityElement` implements the selected factory and
role/frame/label/title/weak-parent accessors. Tahoe metadata reports the class
at eight bytes with no ivars; associated objects hold values and a weak-to-weak
`NSMapTable` holds parent links. All 11 selected method encodings match the
Tahoe schema 9 inventory. This covers only the selected accessor surface, not
the full `NSAccessibility` protocol or its runtime bridge. The reexport audit
uses the cached Tahoe UIFoundation input, not an open target-compatible
UIFoundation build.

Before the selected desktop pass, the refreshed Finder report had 79
overlapping imports, 28 direct exports, eight names through inspected
reexports, and 43 absent. Accessibility role constants and
`NSAccessibilityElement` were direct exports. Cross-link fixtures and
export/import checks are wired into `AppKit/scripts/build-responder.sh`; these
static checks do not establish selector behavior or a visible desktop.

The repository-built desktop pass now includes `NSControl`, `NSButton`,
`NSMenu`, `NSMenuItem`, `NSImage`, `NSImageView`, `NSBox`, `NSColorSpace`,
`NSColorWell`, `NSBezierPath`, `NSSlider`, `NSTextField`, and `NSScrollView`,
plus cross-link fixtures for selected control, menu, image, color-space,
color-well, path, slider, text-field, and scroll-view surfaces.
`NSView setNeedsDisplay:` is a synchronous redraw in this provisional renderer.
Using the exact rebuilt binary, 42 of 79 Finder import overlaps are direct,
eight are reached through the inspected UIFoundation reexport, and 29 remain
missing. All 229 implemented non-destructor methods across these thirteen
classes match Tahoe schema 9 raw encodings. See
[the current ABI evidence](first-window-abi.md). Fixtures are cross-linked,
not executed. Buttons, boxes, sliders, and text fields are not rendered,
menus are not presented, key equivalents ignore modifiers, NSColorSpace ICC
profiles are unsupported, and NSScrollView has no clip-view scrolling
implementation; this is not desktop readiness.
implement accessibility element behavior. `ipsw dyld symaddr` and the
extracted Tahoe AppKit export table both confirm the two symbol names.

The current ABI slice also includes `NSScreen`, `NSPanel`, and
`NSViewController`. Tahoe metadata confirms `NSScreen`'s 312-byte layout and
`_state` offset; its selected frame APIs read the one screen exposed by the
WindowServer connection. `NSPanel` keeps its selected flags in associated
storage, preserving its zero-ivar layout. `NSViewController` preserves its
116-byte layout and selected title, represented-object, and lazy-view methods;
nib loading and containment remain unimplemented. Seven Tahoe-exported
desktop constants and `NSRectFillUsingOperation` are now direct definitions;
cache values confirm font weights and the pasteboard and toolbar string data.
The graphics wrapper maps compositing operations to Core Graphics while
restoring the caller's graphics state.

Build and stage replacements in a guest overlay first. The production
install name will be `/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit`
for the Tahoe ABI. The extracted 25G229 image reports compatibility
version `45.0.0`, current version `2685.70.102`, and reexports
UIFoundation and CollectionViewCore. Include those reexported symbols in
the ABI inventory before choosing which need open substitutes. The
existing pearOS desktop recipe stages `Versions/A`;
validate both dyld client bindings and any required alias in the overlay before
changing the system image. Project setup does not install an AppKit binary.

## Evidence and toolchain

- Reuse the [pears image inventory](../../docs/image-extraction.md) and
  [metadata audit](../../docs/objc-metadata-completeness.md). Use Rust
  `objc-list` JSONL for class contracts and `llvm-nm`/`llvm-objdump` for
  exports and load commands. Record the baseline build, symbol or selector,
  ABI observation and a small reproducer per contract; keep Apple images,
  generated headers and raw dumps in `temp/`, outside git.
  The [first-window inventory](first-window-abi.md) documents the current
  class baseline and the still-unverified ABI work.
- Use [PureDarwin](https://github.com/PureDarwin/PureDarwin) and the existing
  pearOS-XNU-Edition `scripts/lib/darwin-toolchain.sh` and
  `scripts/build-desktop-frameworks.sh` conventions. The bootstrap smoke
  uses the sibling build's staged **open** runtime and the same
  Clang/ld64.lld environment knobs (`DARWIN_CC`, `LD64_LLD`). Its default
  deployment version is `26.5` to match the current pearOS desktop build;
  Tahoe `25G229` remains the reference for AppKit behavior.
- At each implementation gate, test selector/type and symbol parity on the
  host, test observable behavior in a QEMU pearOS guest, and compare a small
  original fixture against the Tahoe reference where available. For visual
  gates, pin resolution, scale, font and appearance; verify geometry and a
  screenshot of the rendered fixture. Capture first-window time and input
  latency before adding controls so later changes have a comparison.

The latest toolbar pass adds `NSToolbar`, `NSToolbarItem`, and
`NSToolbarItemGroup` against Tahoe schema-9 layouts and includes a cross-link
fixture. Basic control mouse-down action dispatch, control background/border
drawing, and slider track/knob drawing are also cross-built. The exact-binary
Finder import overlap is 45 direct, 8 reexported, and 26 absent; this is static
classification, not runtime binding or behavior. No guest boot is part of this
pass.
This static Finder slice adds basic `NSAlert` state and the
`NSMenuToolbarItem`/`NSSearchToolbarItem` subclasses. The new alert API does not
present a window, and toolbar item state is not rendered or delegate-validated.
Exact-binary Finder overlap is now 48 direct, 8 reexported, and 23 missing;
the 101 first-window encoding comparison remains clean. Runtime acceptance is
still deferred.

The subsequent static model slice adds `NSTableColumn` and `NSTabViewItem`
using Tahoe-confirmed 112-byte and 144-byte layouts. Selected state and basic
coding methods are cross-built, not runtime validated. The exact-binary Finder
classification is 50 direct, 8 reexported, and 21 missing; all 50 selected
methods in these classes match Tahoe encodings, while the first-window slice
remains 101/101. Table rendering, tab switching, and runtime acceptance remain
open.

The next pass adds `NSSegmentedControl` state and corrects the inherited
`NSResponder`/`NSView` instance extents so the already-declared `NSControl`
fields and segmented `_scAux` land at Tahoe offsets. Finder overlap is now
51 direct, 8 reexported, and 20 missing. Forty selected segmented-control
method encodings match; drawing/input and the opaque NSView ivar tail remain
unverified. No guest boot was attempted.

The following static slice adds `NSVisualEffectView` fields at the Tahoe
offsets from `0x218` through `0x27c`, including Tahoe's custom private
group-name and corner selectors. Finder imports move to 53 direct, 8
reexported, and 18 missing. Sixty-four of 66 selected methods match Tahoe; the
other two are generated destructors. State accessors are cross-built, not
composited or visually verified.

The next post-commit table slice adds `NSTableCellView` and `NSView` frame
mutation. Tahoe offsets and 18 targeted selectors match; Finder classification
is 55 direct, 8 reexported, and 16 missing. The cell lays out its image and
text child views but is not a table-row renderer. Runtime acceptance remains
deferred.

The popup follow-up adds menu-backed `NSPopUpButton` selection and item
operations while preserving Tahoe's flag-word offset. The popup and table-cell
class slices have 63/63 selected encoding matches; Finder overlap is 57 direct,
8 reexported, and 14 missing. Popup drawing/tracking and complete table
rendering remain unimplemented.

The next table slice adds `NSTableRowView` state, bounded selection alpha and
drop indentation, and reuse reset. Its ivar layout and all 55 selected methods
match Tahoe; Finder overlap is 59 direct, 8 reexported, and 12 missing. This is
not row rendering or runtime table compatibility.

The latest static slice adds `NSCell`, `NSActionCell`, `NSTextFieldCell`, and
`NSTableHeaderCell` state. The base ivar offsets and header-cell no-ivar layout
match Tahoe, and 42/45 selected methods match (the other three are generated
destructors). Finder overlap is 61 direct, 8 reexported, and 10 missing. Cell
editing and all text/header rendering remain open.

This static slice adds an in-process `NSPasteboard` value/type model and
`NSSplitViewItem` state/constraint/accessory handling. Their storage offsets
match Tahoe, 84/85 selected encodings match (only the generated pasteboard
destructor is unmatched), and Finder import overlap is 63 direct, 8 reexported, and 8
missing. System clipboard transport and split-view layout/animation remain
outside this slice.

The controller slice adds Tahoe-layout `NSSplitViewController` item
management and bounded inline-sidebar/divider state. Its added ivars match
through `0xa8`, and 23/24 selected encodings match (the remaining method is a
generated destructor). Finder import overlap is 64 direct, 8 reexported, and 7
missing. The subsequent split-view slice adds matching layout through `0x320`,
equal-share pane geometry, and divider repositioning; all 30 selected methods
match Tahoe. Split-view delegate priorities, pane constraints, child
containment, overlays, divider drawing, and animation remain open.

The tab-controller slice then adds the Tahoe-layout `NSTabViewController`,
item collection and selection, child-view switching, and child lookup.
Its storage matches through `0x88` and all 23 selected methods match Tahoe.
Finder import overlap is 65 direct, 8 reexported, and 6 missing. Tab chrome,
window tabs, and transition animations still require a real `NSTabView`.

The next drag slice adds `NSDraggingItem` and `NSDraggingImageComponent`
storage and value accessors. Their Tahoe ivar layouts match, 24/26 selected
encodings match (two generated destructors are excluded), and Finder overlap is
66 direct, 8 reexported, and 5 missing. Drag sessions, rendered images, and
transport remain unimplemented.

The subsequent `NSText` slice preserves the Tahoe `_ivars` pointer at `0x218`
and implements string/selection editing plus text-state properties. Its 47
selected methods match Tahoe, and Finder overlap is 67 direct, 8 reexported,
and 4 missing. It is still not a TextKit or text-rendering implementation.

The `NSWorkspace` pass adds singleton and notification-center access, fixed
accessibility defaults, label name/color values, and LaunchServices-backed URL
opening and default-application queries. Desktop icon lookup, live accessibility
preferences, frontmost applications, and Finder activation still need platform
service integration.

The `NSBrowser` pass preserves the Tahoe ivar sequence from `_delegate` at
`0x258` through `_titlebarOverhangObservation` at `0x2f0` and implements
stored browser options, selection/path state, visible-column bounds, and
basic column bookkeeping. Its fixture cross-links, but no browser columns are
populated from a delegate, and matrix lookup, row rendering, navigation,
column reuse, and autosave behavior remain incomplete.

`NSWindow` now declares all 54 Tahoe ivars at matching names, types, sizes and
offsets. Pear-specific server and drawing state is associated out of line.
This aligns the measured base layout and NSPanel's inherited boundary; the
remaining NSWindow API behavior is still partial.

With the superclass storage declared in `NSWindow.h`, `NSSavePanel` now
preserves all 29 Tahoe ivar names and offsets, and `NSOpenPanel` adds no
instance fields. The implementation stores panel options and selected URL
state, but does not present the system open/save service: `runModal` cancels
and sheet completion is immediate. URL security scopes, delegate validation,
file coordination, and Finder-style panel UI remain absent.

The `NSTableView`/`NSOutlineView` pass adds a base-size anchor, table column
and selection state, and the outline subclass's 28 exact ivar names/offsets.
The base table's 50 Tahoe ivars are represented by an opaque reserved span,
not field-by-field parity. Reload can ask a basic row-count data source, but
table/outline rows, cell views, expansion traversal, drawing, editing,
accessibility, and drag/drop remain incomplete.

Ten additional slices now cross-link: `NSClipView`, `NSProgressIndicator`,
`NSPathControl`, `NSTabView`, `NSCursor`, `NSWindowController`, `NSPopover`,
`NSStepper`, `NSLevelIndicator`, and `NSStatusItem`. Layout checks match all
measured subclass ivars for nine of these; `NSLevelIndicator` has no Tahoe
subclass ivars. These are state/API slices rather than full behavior. In
particular, scroll animation and document updates, progress animation,
path-browser interaction, tab chrome, WindowServer cursor resources, nib and
document lifecycle, popover presentation, stepper tracking/cell delegation,
level-indicator drawing, and status-bar rendering/menu tracking are incomplete.
No fixture has been guest-run.

## Build and track from the repository root

```sh
PEAROS_ROOT=/path/to/pearOS-XNU-Edition bash AppKit/build-smoke.sh
PEAROS_ROOT=/path/to/pearOS-XNU-Edition bash AppKit/scripts/test-window-host.sh
cargo test --manifest-path tools/appkit-progress/Cargo.toml
cargo run --quiet --manifest-path tools/appkit-progress/Cargo.toml
cargo run --quiet --manifest-path tools/appkit-progress/Cargo.toml -- --watch
cargo run --quiet --manifest-path tools/appkit-progress/Cargo.toml -- --write
cargo run --quiet --manifest-path tools/appkit-progress/Cargo.toml -- --check
cargo build --release --locked --manifest-path tools/appkit-progress/Cargo.toml
python3 -m unittest discover -s tests -p test_appkit_progress.py -v
```

Set `PEAROS_DARWIN_STAGE` if the open runtime is staged outside
`$PEAROS_ROOT/build/darwin/stage`. The smoke output goes to ignored
`AppKit/build/smoke/`; it is a probe dylib, not a guest execution test.

[`AppKit/progress.json`](../progress.json) is the source of truth. Give each
gate a stable ID and list prerequisites before dependent gates. Add
`evidence` with the repository-relative path to the passing test or recorded
verification when a gate is met. The tracker checks prerequisites and file
existence; a reviewer checks what the evidence demonstrates. `--watch`
updates in the terminal as the manifest changes (arrows to scroll, `q` to
quit); `--write` updates only the README's generated block; `--check` fails
on drift. Percentages count verified gates **within each milestone**,
not estimated API coverage. The setup milestone can reach 100% while
framework implementation remains at 0%.

The terminal view uses [Crossterm](https://github.com/crossterm-rs/crossterm)
(MIT).
