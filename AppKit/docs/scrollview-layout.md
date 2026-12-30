<!-- SPDX-License-Identifier: MIT -->
# NSScrollView viewport and indicators

`NSScrollView.tile` now sizes its `NSClipView` from the scroll view bounds and
the required scroller flags. With autohide enabled, it iterates horizontal and
vertical visibility until the document and remaining viewport agree, then
lays out lightweight local indicators. Their thumb lengths use the visible to
document extent ratio, and their positions follow the clip bounds origin.
`NSClipView.contentSize` follows document bounds while automatic sizing is
enabled. Frame, document, scroller, and autohide changes retile the viewport;
scroll requests redraw the indicators.

The indicators are repository views with a simple track and thumb. They are
not Tahoe `NSScroller` instances. Clicking the track pages the clip by 90
percent of the visible extent; dragging a thumb maps its travel to the
document's scrollable range. The fixture checks page and thumb movement as
well as both indicators for an oversized document and their removal for a
small one. A local overlay style preserves the full content viewport, draws
compact edge indicators above content, and flashes them for 0.9 seconds after
scrolling; repeated scroll input extends the idle timeout. The timer uses a
generation token so old callbacks cannot hide indicators from newer input.
This has no fade animation and does not reproduce Tahoe's native scroller
parts or layout helper. The fixture checks overlay geometry, initial
visibility, explicit flashing, scroll-triggered visibility, and restoration
of legacy reserved-space layout. The fixture has not been rebuilt in the
incomplete SDK stage.

Static evidence uses `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the exact extracted `temp/extracted/AppKit` artifact (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` reports `NSScrollView.tile` at `0x7ff806e51d77` and the
`hasVerticalScroller`, `hasHorizontalScroller`, and `autohidesScrollers`
properties as signed-char accessors. `ipsw dyld a2s` identifies that tile
address as `-[NSScrollView tile]`; Rizin shows it consulting scroller objects
and the layout state before updating the scroll view. This supports the
layout entry point and property encodings; it does not establish equivalence
for the local indicator rendering. `ipsw class-dump` also identifies Tahoe
`NSScroller.mouseDown:` at `0x7ff807a1141a` and `trackKnob:` at
`0x7ff807a1018d`. Rizin shows the mouse-down path entering tracking and the
knob path mapping pointer motion to scroller state. The local private-view
handlers use the same broad page/drag model; they do not implement Tahoe's
`NSScroller` class or track/knob appearance. `NSScrollView.setScrollerStyle:`
is at `0x7ff806f790f8`; Rizin shows it forwarding the style to its scroller
implementation pair and conditionally updating existing scrollers. Tahoe's
`flashScrollers` entry at `0x7ff80704e2d8` is a short forwarding stub, so it
does not establish the timing or presentation semantics used here. The
neighboring `NSScrollerImp.drawKnobWithAlpha:` at `0x7ff807f6ca56` confirms
alpha-based knob drawing exists in the native stack, but this local slice
does not implement that fade path. These are static API and call-path facts,
not runtime parity claims.
