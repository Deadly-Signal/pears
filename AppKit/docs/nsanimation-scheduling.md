# NSAnimation scheduling

`NSAnimation` now advances on the run loop where `startAnimation` is called.
It resets progress, asks the optional delegate for start approval, and ticks at
the configured frame rate. Completion invalidates the timer and calls
`animationDidEnd:`; an explicit stop calls `animationDidStop:`. Progress marks
are normalized, sorted, deduplicated, and delivered when a timer tick crosses
them. The weak delegate relationship and timer are stored out of line, so the
Tahoe instance layout stays unchanged.

This implementation uses an `NSTimer` in run-loop modes. Tahoe can use a
display link, a fallback timer, blocking modes, chained animations, and more
specific run-loop mode behavior. The implementation now supports one-shot
start and stop links: a target animation can start or stop when another
animation crosses a progress threshold. Trigger records are held out of line
on the source animation and hold weak references to dependent animations, so
chaining does not change the Tahoe ivar layout or create retain cycles.
Thresholds are finite values in `[0, 1]`; a threshold already passed applies
immediately. `animationBlockingMode` stores Tahoe's two-bit mode value inside
the measured `_aFlags` word. The default blocking mode pumps only a private
animation run-loop mode until completion or stop, so ordinary user input modes
do not run. Nonblocking mode schedules through `runLoopModesForAnimating`,
with common modes as the default. Changing the property while an animation is
active affects its next start, not the current timer. `NSAnimationNonblockingThreaded`
is exposed but still uses the nonblocking current-thread scheduler; true
separate-thread delivery and a display-link source remain open.

## Tahoe evidence

The static API source was `ipsw class-dump` against
`temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
`NSAnimationDelegate` declares `animationShouldStart:`, `animationDidStop:`,
`animationDidEnd:`, `animation:valueForProgress:`, and
`animation:didReachProgressMark:`. `NSAnimation` declares the delegate,
progress-mark, run-loop-mode, start/stop, and frame-rate APIs while retaining
the measured 0x70-byte instance layout.

Rizin inspected the exact extracted `temp/extracted/AppKit` image, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`:

```sh
ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSAnimation --re -V
ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --proto NSAnimationDelegate -V
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806ffd328; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80762c0a0; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806ffc8bb; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80762c617; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80762c67e; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff80762d51c; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806ffab46; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff806ffd5bd; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff8070500cb; af; pdf' temp/extracted/AppKit 2>/dev/null
```

The disassembly shows start approval and animation-state setup, the fallback
timer construction, and progress clamping with progress-mark handling. Tahoe's
`startWhenAnimation:reachesProgress:` at `0x7ff80762c617` and
`stopWhenAnimation:reachesProgress:` at `0x7ff80762c67e` validate progress in
the `[0, 1]` range, store the dependent animation and threshold at offsets
`0x38`/`0x40` or `0x48`/`0x50`, then register the source with the other
animation. `_addTargetAnimation:start:atProgress:` at `0x7ff80762d51c` creates
a target record and stores it in the source's progress-mark collection. These
addresses come from the exact extracted image above; they document Tahoe's
static wiring and do not establish repository runtime compatibility. Tahoe's
`setAnimationBlockingMode:` at `0x7ff806ffab46` masks the value to two bits and
stores it at bit offset 16 in `_aFlags`; `animationBlockingMode` at
`0x7ff806ffd5bd` reads that field. `runLoopModesForAnimating` at
`0x7ff8070500cb` returns nil in the inspected Tahoe image. The local
implementation instead uses common modes for the nonblocking mode and a
private animation-only mode for the blocking path.

The fixture covers threshold-driven start and stop, a direct `currentProgress`
jump across a trigger, default blocking-mode completion, and nonblocking mode
selection. It is cross-compiled with warnings as errors but has not been run.
