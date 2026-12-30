# Live scroll notifications

`NSScrollView.scrollWheel:` applies each finite double-precision delta to its
active `NSClipView` and emits `NSScrollViewDidLiveScrollNotification` after the
bounds update. Events with explicit gesture or momentum phases start one live
scroll bracket and end it on `Ended` or `Cancelled`. A phase end followed by a
momentum begin keeps the bracket open until the momentum phase ends. Continuous
events without phases use a generation-checked 150 ms main-queue idle fallback;
stale timer blocks cannot end a newer gesture. Discrete wheel events produce a
did-live update without a will-start/did-end pair.

`NSEvent.phase` and `momentumPhase` are available in the Tahoe 26 ABI. This
implementation stores those values as associated state, preserving the
measured `NSEvent` and `NSScrollView` instance layouts. The current WindowServer
client event still exposes only continuous state and deltas, so phase values
must be supplied by an event producer that has the native phase information.
Events with no phase retain the existing precise-scroll idle fallback.

`NSClipView.scrollWheel:` forwards the original scroll event to the nearest
ancestor `NSScrollView`. This lets events delivered to the content clip retain
their gesture and momentum phases through the scroll view's notification
bracket. The clip's constrained `setBoundsOrigin:` now updates inherited view
bounds, so observers see the same origin returned by `bounds`. The focused
`nsclipview.m` fixture sends a gesture plus momentum sequence through the clip
and checks start, update, and end notification order (`SUUUE`). The forwarding
adapter is repository API with Objective-C encoding `v@:@`.

Static evidence came from Tahoe 25G229 x86-64h:

- `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSScrollView --re -V`
- `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSEvent --re -V`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806fa5c57; pd 30' temp/extracted/AppKit`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80705a42a; af; pdf' temp/extracted/AppKit`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80705a5e8; af; pdf' temp/extracted/AppKit`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff8070a4f4c; af; pdf' temp/extracted/AppKit`
- `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h /System/Library/Frameworks/AppKit.framework/AppKit --class '^NSClipView$' --re -V`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806e32f48; af; pdf' temp/extracted/AppKit`

Artifact hashes: cache `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`;
extracted `AppKit` `398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`.
The cache class dump contains no `NSClipView.scrollWheel:` implementation; that
forwarder is a small event-routing adapter for this rewrite. Its Objective-C
method encoding is `v@:@`. Tahoe's native
`setBoundsOrigin:` implementation at `0x7ff806e32f48` calls superclass bounds
handling before its clip-specific follow-up, which supports keeping the
constrained origin in the inherited bounds state.

Rizin confirms Tahoe's event phase getter reads the event phase from the
CoreGraphics event, while the momentum-phase getter reads the momentum field
and maps unsupported values to none. The precise-delta getter returns the
cached/configured precision result. The NSScrollView delegate callback checks
its cached delegate-implements bit before invocation.
The host server event structure is in the separate `pearOS-XNU-Edition`
checkout and records only continuous scroll input, not momentum phases.

The `nsscrollview.m` fixture counts one start notification across a phased
gesture and momentum sequence, checks one explicit end notification, and
asserts that fractional deltas remain intact in the final clip bounds. No
guest was booted.
