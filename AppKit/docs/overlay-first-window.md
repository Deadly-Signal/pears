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
Style variants, text truncation policy, image placement options, pressed-state
tracking, and live presentation remain incomplete.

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
