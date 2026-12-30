# NSAnimation scheduling

`NSAnimation` now advances on the run loop where `startAnimation` is called.
It resets progress, asks the optional delegate for start approval, and ticks at
the configured frame rate. Completion invalidates the timer and calls
`animationDidEnd:`; an explicit stop calls `animationDidStop:`. Progress marks
are normalized, sorted, deduplicated, and delivered when a timer tick crosses
them. The weak delegate relationship and timer are stored out of line, so the
Tahoe instance layout stays unchanged.

This implementation uses an `NSTimer` in common run-loop modes. Tahoe can use a
display link, a fallback timer, blocking modes, chained animations, and more
specific run-loop mode behavior. Those paths are not implemented here.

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
```

The disassembly shows start approval and animation-state setup, the fallback
timer construction, and progress clamping with progress-mark handling. This is
static reference evidence; the repository implementation has not been
runtime-compared with Tahoe.
