<!-- SPDX-License-Identifier: MIT -->
# NSView tracking rectangles

`NSView` stores tracking rectangles in associated state, preserving the Tahoe
instance layout. Each view assigns stable positive tags, keeps a weak owner,
and records the caller's `userData` pointer. `NSWindow.sendEvent:` updates the
view tree for pointer events and sends enter/exit events only when a rectangle
changes state. Removing a tag is idempotent. Hidden views report an exit on the
next pointer event.

The focused `nsview_display` fixture covers entry, exit, tracking number,
`userData`, and removal. Pointer departure without a later event in that
window, and server-side tracking-area registration, remain open.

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
