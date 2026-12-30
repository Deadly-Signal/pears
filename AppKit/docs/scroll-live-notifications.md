# Live scroll notifications

`NSScrollView.scrollWheel:` now applies each finite event delta to its active
`NSClipView`, emits `NSScrollViewDidLiveScrollNotification` after the bounds
update, and brackets precise/continuous input with the will-start and did-end
notifications. A generation counter refreshes a 150 ms main-queue idle timer;
stale timer blocks cannot end a newer gesture. Discrete wheel events produce a
did-live update without a will-start/did-end pair, matching AppKit's documented
legacy-mouse behavior.

The WindowServer client event currently exposes `continuous` and deltas but no
explicit gesture phase or momentum marker. The idle timeout is therefore a
best-effort gesture end signal; exact begin/change/end and momentum phase
forwarding remain pending a transport ABI extension. Each incoming momentum
delta is still applied through the same clip-view path.

Static evidence came from Tahoe 25G229 x86-64h:

- `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSScrollView --re -V`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80705a919; af; pdf' temp/extracted/AppKit`
- `rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff8070a4f4c; af; pdf' temp/extracted/AppKit`

The first Rizin address is Tahoe `-[NSScrollView scrollWheel:]`; its body
creates/uses the scrolling behavior object and forwards the event. The second
is `_informDelegateUserDidLiveScroll`; it checks the cached delegate-implements
bit before invoking the live-scroll callback. The host server event structure
is in the separate `pearOS-XNU-Edition` checkout and records only continuous
scroll input, not momentum phases.

The `nsscrollview.m` fixture counts one start notification across a precise
sequence, one update per precise and discrete event, and checks accumulated
clip bounds. The full AppKit fixture cross-link is pending integration; no
guest was booted.
