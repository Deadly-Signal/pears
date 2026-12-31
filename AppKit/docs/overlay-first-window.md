# Bootstrap first-window overlay

## What was verified

On 2026-12-30, a projected AppKit framework and an original fixture were
injected into a disposable copy of the existing pearOS root image and booted
with QEMU MCP (`q35`, TCG, Haswell, 2 vCPU, 2 GiB, OVMF, VirtIO GPU/tablet).
The guest serial console first reached the desktop (`WindowServer: connected
to PearHID`). Running `/usr/libexec/pearos/pears-first-window &` produced:

```text
PearsFirstWindow: PASS framework-loaded identity=pears-appkit-overlay-1
PearsFirstWindow: PASS window-shown visible=1
PearsFirstWindow: PASS key-code=7
PearsFirstWindow: PASS window-close visible=1->0
```

`pears-appkit-overlay-1` is exported by this repository's
`AppKit/src/identity.c`, proving that the projected binary contained our
code. Before the QEMU `x` key event, a QMP screenshot at 1280×720 showed
the fixture's interior sample at `(300,450)` as RGB `(31,184,61)` (green).
After the event it was RGB `(31,82,219)` (blue), matching the fixture's
drawing branches. After the timer closed the window, `-[NSWindow isVisible]`
was false, the fixture printed the close marker and the screenshot no longer
showed the window. A first run without a key before the 25-second timer
failed with `PearsFirstWindow: FAIL no key before timeout`; the second run
received the key in time and passed all four markers.

This is a **bootstrap projection**, not a clean-room completion of AppKit:
the framework binary is relinked from the existing pearOS AppKit and CoreUI
object files in the sibling checkout, plus our identity object. It inherits
that implementation's behavior and limits. The fixture, version metadata,
overlay packaging, and identity object are in this repository. The test
demonstrates the packaging, guest load, text-free drawing, one keyboard
path, programmatic window close, and a fixture exit path. It does not prove
Tahoe ABI parity, mouse/close-button input, full AppKit API coverage, or a
standalone framework built solely from this repository.

## Reproduce

```sh
PEAROS_ROOT=/path/to/pearOS-XNU-Edition ./AppKit/scripts/package-overlay.sh
```

Choose a fresh `APPKIT_OVERLAY_OUT` if the default output already exists.

The script relinks the projected framework at
`AppKit/build/overlay/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit`
with install name `Versions/C`, compatibility version `45.0.0` and current
version `2685.70.102`, compiles `AppKit/tests/first-window.m`, injects both
into a copied root image, and writes an ISO under `AppKit/build/overlay/`
(or `APPKIT_OVERLAY_OUT`). The SHA-256 of the sibling root image used for
this run was not captured, so the exact guest root image can change when
that sibling is rebuilt.

Boot the resulting ISO with VirtIO GPU/tablet, OVMF, and a disposable OVMF
variable store. Wait for `WindowServer: connected to PearHID`, send
`/usr/libexec/pearos/pears-first-window &` on the serial console, capture a
QMP screendump after `PASS window-shown`, send a QEMU `x` key, capture
another screenshot,
and wait for the close marker. Stop the VM afterward. A firmware change or
root image update may require revisiting the ROM paths and the fixed ESP
size. Generated images and screenshots remain untracked.

## Repository-owned responder slice

`AppKit/src/NSResponder.m` is a separate, partial implementation: weak
successor links, focus defaults, and forwarding for key, modifier and basic
mouse events. The fallback does not yet beep. Its class layout, lifetime
semantics and remaining selectors have not been verified against Tahoe.

For an isolated guest test, set `PEAROS_DARWIN_SDK` to a PureDarwin SDK,
`APPKIT_PARTIAL_ONLY=1`, and `APPKIT_OVERLAY_OUT` to a fresh directory before
running `package-overlay.sh`. This replaces the guest system AppKit with the
repository's small framework; it is not the bootstrap overlay. Run
`/usr/libexec/pearos/responder/pears-responder` on the serial console.
The fixture checks a private implementation marker, event forwarding,
fallback, weak-link clearing and focus defaults.

On 2026-12-30 the isolated guest printed
`PearsResponder: PASS forwarding, fallback, weak link, focus defaults` and
`TEST_DONE:0`. The partial framework in that root image was 18,640 bytes;
the regular desktop applications failed to launch because the implementation
does not yet supply their AppKit symbols. This test does not demonstrate a
window using repository-owned AppKit.

On 2026-12-30, a subsequent partial-only guest also exercised the
repository-owned `NSView` initial geometry slice. The serial fixture printed
`PearsView: PASS initial frame and bounds` and `VIEW_EXIT:0`. It checked a
nonzero frame, zero-origin bounds with matching size, and the default empty
view. This does not test frame mutation, view hierarchy, drawing, input, or
window integration. The current ivar layout does not match the inventoried
Tahoe layout and is not an ABI compatibility claim.

The next `NSView` slice adds retained subviews, weak superview links,
reparenting, responder-chain links and cycle prevention. The fixture covers
duplicates, cycles, reparenting, removal and subview snapshots. It cross-builds
on the host, but has not yet run in a guest. Invalid-cycle behavior is
provisional; view notifications, window propagation, drawing and Tahoe ABI
layout remain unimplemented.

`AppKit/src/NSWindow.m` and `AppKit/src/window/` provide a first
undecorated window-server request path against the staged open pearOS
WindowServer client. Host tests exercise lifecycle and error handling with
fakes; the separate SkyLight adapter also has a fake test. No live server call has been
verified. The slice rejects nonzero style masks, non-buffered backing and
deferred creation; it does not render content, verify keyboard focus, convert
coordinates, implement decorations or report server failures to callers.
The normal desktop and first-window fixture are not yet supported.

`NSWindow` now has a provisional `makeFirstResponder:` transition. A
host-side C test verifies same-responder, refusal to resign, rejection by
the candidate, successful transition and nil fallback. The Objective-C
integration cross-builds but has not run in a guest. This is local responder
selection only: server event reception, responder membership checks and
drawing are not implemented. The staged
SkyLight interface does not expose the sibling `ws_win_set_key` operation;
the latter uses the sibling WindowServer client protocol instead.

Content-view replacement now moves first-responder focus back to the window
when the departing subtree owned it, and clears mouse-down captures before
detaching that subtree. The first-window fixture checks replacement and
restoration with nested child views, including old/new `window` ownership and
focus fallback. This fixture was cross-built in the repository-owned ABI pass;
the assertions have not been executed in a guest and do not establish live
server behavior.

The partial framework now also contains a key-only `NSEvent` and
`NSWindow sendEvent:` routes key-down, key-up and modifier changes to its
first responder. The C event-type dispatcher has host tests; Objective-C
dispatch and the private event initializer are cross-built, not exercised.
The provisional event pump constructs key events but has not run in a guest.
`NSApplication` now exposes Tahoe-shaped `postEvent:atStart:` and
`nextEventMatchingMask:untilDate:inMode:dequeue:` methods. They use an
associated, synchronized queue; the run loop pumps the shared WindowServer
connection, queues events with a weak owning-window mapping, then dispatches
the dequeued event. Masks match the low 64 event-type bits, and `dequeue:NO`
peeks without removal. Run-loop mode is used only while waiting for events;
modal/tracking-mode filtering and event classes above bit 63 are unsupported.
Queue waits share an associated `NSCondition` with producers, so posted events
wake a waiting dequeue and `stop:` broadcasts to the run loop. The native
WindowServer poll remains capped at 10 ms to keep its source and run-loop work
moving. Running-state reads and writes are synchronized. This is repository
behavior; Tahoe's `stop:` at `0x7ff80763d672` also updates modal return and
process-wide app-running state, which this slice does not implement. Tahoe's
event dequeue entry at `0x7ff807a7890e` delegates into its event-routing
implementation and tracks recursive dequeue state; it does not establish the
repository queue's wake behavior.
The focused fixture cross-compiles for ordering, masking, peeking, dequeue,
and expired deadlines. The full fixture link and live dispatch remain pending.
Queued `NSEvent` instances also retain their source-window association through
weak-to-weak storage, matching Tahoe without adding ivars. Tahoe's
`-[NSEvent window]` is at `0x7ff806f1dfd3`; Rizin confirms weak loading and an
`NSApp` fallback path. The queue fixture checks that association.
The C event router now defers storage release when its owner is destroyed from
inside a callback, stops dispatching later receivers, and frees its storage
when the outermost route unwinds. A host fixture covers this lifetime edge;
this does not change the current key and pointer event surface.

The server's `WS_EV_SCROLL` includes `dx`, `dy`, a continuous-delta flag, and
CGEvent modifier flags. The transport now preserves those fields in `NSEvent`
and routes type 22 through `NSResponder scrollWheel:`. `NSScrollView` applies
the deltas to its clip-view bounds, which clamp to the document extent. Tahoe
`ipsw class-dump` confirms the scroll selectors; Rizin shows Tahoe
`NSScrollView scrollWheel:` delegates to its scrolling behavior. The local
implementation is a basic delta path: it does not model phases, momentum,
natural-direction inversion, or animated scrolling. Cross-build and fake
transport checks pass; visible and live input remain unverified.
The Rizin input was `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`), and
the declarations came from
`temp/dyld-local/dyld_shared_cache_x86_64h` via `ipsw class-dump`.

For a detached view, `NSView display` invokes `drawRect:` with its bounds
without a graphics context. Attached views request a window redraw. Frame
changes, subview attachment, and removal now invoke that invalidation path, so
the current full-tree renderer clears the previous placement and draws the new
tree. The detached-view fixture checks callback arguments and that a changed
frame redraws once while an identical frame does not; both fixture and
framework cross-linked in the 2026-12-30 PureDarwin build. This is still
synchronous whole-window drawing: there is no dirty-rectangle accumulation,
deferred display scheduling, layout notification, or live guest verification.

`NSWindow orderOut:` now requests the existing WindowServer visibility
transition while retaining the window and surface for a later order-front.
`NSButton` paints its title through CoreText and its image through the current
graphics context. Its content and selected state setters request redraws.
The button now tracks left-button down, drag-out/drag-in, and up through the
window's captured mouse target. It highlights while the pointer is inside and
fires target/action only on release inside; a cross-link fixture covers cancel,
re-entry, and disabled cases. This behavior is local to the current discrete
pointer events and is not guest-verified. Style variants, keyboard equivalents,
full image-position layout, and live presentation remain incomplete.

`NSScrollView` now owns a child `NSClipView`, routes its document view and
scroll requests through that clip, and resizes the clip with the scroll
view. `NSClipView` constrains finite bounds origins to document extents and
reports the visible rectangle clipped to document bounds and content insets.
Explicit content size is honored for scroll-range calculation. Tahoe
`ipsw class-dump` locates `NSClipView setDocumentView:` at `0x7ff806e32652`,
`setBoundsOrigin:` at `0x7ff806e32f48`, and `scrollToPoint:` at
`0x7ff806e81fd3`; Rizin confirms the setter path updates bounds before
additional scroll handling. The reference artifact is
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
The scroll fixture checks clip ownership, viewport sizing, bounded scroll,
inset clipping, and invalid coordinates. The expanded fixture and framework
cross-linked in the final 2026-12-30 build. Wheel deltas route through
`NSResponder` into `NSClipView`; gesture and momentum forwarding and live
presentation remain absent.

Window resizing uses the shared `ws_conn` and `ws_win_set_frame` ShapeWindow
request, then allocates and binds a replacement shared buffer before releasing
the old one. If replacement fails, it restores the previous server frame and
keeps the old backing. `setContentSize:` and `setFrame:display:` are wired to
this path. Host fakes cover validation,
buffer replacement and allocation failure; live WindowServer resize behavior
has not been guest-tested. Static Tahoe evidence remains separate:
`ipsw class-dump` reports `-[NSWindow setContentSize:]` at `0x7ff80701add2`
with raw encoding `v32@0:8{CGSize=dd}16`; Rizin confirms the implementation
performs additional frame handling. That reference does not establish
repository runtime compatibility. The class dump used
`temp/dyld-local/dyld_shared_cache_x86_64h`
(SHA-256 `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`);
Rizin used the extracted `temp/extracted/AppKit`
(SHA-256 `398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).

The NSApplication declaration now matches Tahoe's 43 ivars, names, offsets,
sizes, and type encodings, with a 332-byte instance size. Reference metadata
comes from the cache inventory generated from
`temp/dyld-local/dyld_shared_cache_x86_64h`; repository metadata comes from
`raw-methods` reading the exact rebuilt
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit` (SHA-256
`be9c61ed4f3e46a4bd0656776dc517c95176b147c8d8423f6fd922ccfd9706a3`). A
normalized comparison of instance size and each ivar's name, offset, size,
and type encoding is byte-for-byte equal. The event queue, window map, and
wake condition remain associated out-of-line, so they add no instance ivars.
Rizin inspection of Tahoe `-[NSApplication isRunning]` at `0x7ff806dd0b61`
reads the `_running` short at ivar offset `0x118` (280), matching the
repository declaration and use.

The sibling SkyLight client keeps its `ws_conn` private
(`third_party/pearOS-SkyLight/client/skylight.c`). The sibling
`ws_win_set_key` and pushed-event APIs require that connection; creating an
independent `ws_conn` may use the wrong server ownership and receive the
wrong events. Surface/buffer setup and flush are likewise separate from
creating a SkyLight window. The next backend integration must preserve
connection identity rather than assuming a window ID is sufficient.

The partial `NSWindow` now creates its own windows using one process-shared
`ws_conn`, rather than the separately maintained SkyLight singleton. Its
window backend is host-tested against fake client calls and cross-built
against the staged library. It accepts only integral server coordinates.
It must not use a SkyLight-created window with this independent connection;
the SkyLight adapter remains available only as a separate path.

`AppKit/src/window/window_transport.c` adds a host-tested transport contract
for connection identity, key requests, event polling, and surface/buffer
lifetime. It rejects a mismatched connection ID, passes events through with
their owning window ID, and retains failed teardown state for retry. Tests use
fake operations only. The `ws_client` provider now uses the same `ws_conn`
as the window backend to add a surface, create and bind a buffer, request
key focus, flush, and poll pushed events. `NSWindow` creates the surface and
requests focus after ordering. A provisional `NSApplication` loop polls and
routes key events by window ID to the first responder. The callback routing
is host-tested with fake client calls; the Objective-C loop is cross-built
only. It is single-threaded and does not yet expose modifier flags. Pointer
move/down/up and drag types are mapped explicitly, with button transition
state maintained by the transport; window-local y is converted from the
server's top-down convention into Cocoa's y-up coordinates. Host fakes cover
these mappings. `NSView hitTest:` finds the frontmost descendant and a window
captures a mouse-down receiver through drag/up. Live delivery remains
unverified. `NSView` point conversion now
maps through hierarchy frames/bounds including flipped views; host tests cover
its geometry kernel, not Objective-C hierarchy or guest behavior.
Window title storage is also present, but title chrome and server title updates
are absent. Screen placement uses a single top-left-origin server display.
The provider treats `ws_cbuf_release` as locally final even if its server
request fails, because that function destroys local resources on error.
These paths are cross-built and tested with fake `ws_client` calls, not a live
server. `NSWindow display` now creates a CoreGraphics bitmap context over the
checked mapped BGRA buffer, invokes the content view's `drawRect:`, releases
the context and requests a surface flush. It snapshots the content hierarchy,
draws parent before children, maps frame and bounds coordinates including
flipped orientations, and clips each subtree to its ancestors. Host fakes test nested transforms,
clipping, sibling state and draw ordering. The Objective-C/CoreGraphics path
is cross-built only; invalidation, actual pixel orientation and
presentation remain unimplemented or unverified. The dirty rectangle is the
whole view bounds rather than the precise visible intersection.

`NSTextField` now draws its current string or placeholder with CoreText,
using its stored text color, text alignment, background, bezel/border flags,
and content clipping. Text and display-property setters invalidate the view.
This is still a one-line, noneditable visual slice: wrapping, truncation,
selection, and keyboard editing are not implemented. The implementation and
fixture cross-linked in the final framework build; no live presentation was
attempted.

## Clean-room shim guest run (2026-12-31)

The repository-owned framework (commit `237b815`, built at
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`, SHA-256
`9e2a3b487233f0dc254b3d9f10e0e54ea500caf8c3cad797bbdcec3361f25d63`) was
loaded in a disposable pearOS guest using the test-only open shims in
`AppKit/tests/shims/`. `AppKit/scripts/package-shim-iso.sh` replaces the
guest AppKit and injects those shims plus the fixtures; no Apple binary is
copied into the image.

Guest serial markers:

```text
FONT_EXIT:0
CVC_EXIT:0
AppKitSmoke: PASS framework-loaded identity=pears-appkit-overlay-1
AppKitSmoke: PASS window-shown visible=1
AppKitSmoke: PASS key-code=7
AppKitSmoke: PASS window-close visible=1->0
```

QMP screendumps showed the drawn window interior as RGB `(31,184,61)` before
the `x` key and `(31,82,219)` after `drawRect:` redrew on key-down; after
close the sampled pixels were desktop content. The run fixed a real recursion
between `NSWindow -effectiveAppearance` and its content-view root. The shims
are not complete UIFoundation/CollectionViewCore: with this AppKit, guest
Finder/TopBar still fail on missing app-visible symbols (`_NSForegroundColorAttributeName`,
`_OpenWindowDisplay`), so desktop application compatibility remains open.
