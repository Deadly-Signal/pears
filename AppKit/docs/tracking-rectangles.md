<!-- SPDX-License-Identifier: MIT -->
# NSView tracking rectangles

`NSView` stores tracking rectangles in associated state, preserving the Tahoe
instance layout. Each view assigns stable positive tags, keeps a weak owner,
and records the caller's `userData` pointer. `NSWindow.sendEvent:` updates the
view tree for pointer events and sends enter/exit events only when a rectangle
changes state. Removing a tag is idempotent. Hidden views report an exit on the
next pointer event.

The focused `nsview_display` fixture covers local entry/exit, server-style
tagged entry/exit delivery, tracking number, `userData`, and removal. The event
router also synthesizes an exit for the previous registered window before it
routes pointer input into a different window in the same AppKit process. The
WindowServer transport maps native tracking enter/exit events and reconstructs
their 64-bit tags.

The current `ws_client.h` exposes pushed-event polling but no client tracking
region registration call. Native WindowServer tracking events are translated
when supplied by the server, but local NSView rectangle registration is not yet
installed as a server region. The in-process handoff cannot report pointer
departure to another process when no event returns to this process.

## Tahoe evidence

Static evidence came from `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and the
matching extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `NSView`'s `addTrackingRect:owner:userData:assumeInside:`
and `removeTrackingRect:` selectors, plus `NSEvent`'s
`enterExitEventWithType:location:modifierFlags:timestamp:windowNumber:context:eventNumber:trackingNumber:userData:`,
`trackingNumber`, and `userData`.

Rizin inspected the extracted Tahoe implementations at `0x7ff8077b1f13`
(`addTrackingRect:`), `0x7ff8077b1fcd` (`removeTrackingRect:`), and
`0x7ff806f62247` (enter/exit event factory), using the required x86-64h
disassembly options. This is reference evidence and does not claim runtime
equivalence for the repository implementation.

### WindowServer tracking payload

The runtime event payload is checked against the sibling pearOS WindowServer
source included by `AppKit/scripts/build-responder.sh` from `PEAROS_ROOT`.
`$PEAROS_ROOT/third_party/pearOS-WindowServer/include/ws.h`
defines `WS_EV_TRACK_ENTER` / `WS_EV_TRACK_EXIT` and the `ws_event` fields.
`$PEAROS_ROOT/third_party/pearOS-WindowServer/src/server.c:1855`
puts the low 32 bits of a tracking-region ID in `key` and the high 32 bits in
`dy`. `$PEAROS_ROOT/third_party/pearOS-WindowServer/src/client.c:105`
copies `key` and `dy` unchanged from the pushed wire message into `ws_event`;
`$PEAROS_ROOT/third_party/pearOS-WindowServer/include/ws_client.h:74`
exposes `ws_conn_next_pushed_event` but no tracking-region registration call.
`ws_transport.c` now reconstructs that ID and `window_events.m` turns it into
the matching AppKit enter/exit event. This validates the field mapping from
source, not server registration or live delivery.
