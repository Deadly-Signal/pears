# NSProgressIndicator

The Tahoe x86-64 class layout is read directly from
`temp/dyld-local/dyld_shared_cache_x86_64h` with `ipsw class-dump`. Its range,
animation delay, observed progress, font, provider, flags, and configuration
ivars occupy `0x218` through `0x260`; the implementation keeps those offsets
unchanged and stores timer phase and extra presentation properties as
associated state.

The static comparison target was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`.
`ipsw` reports `setDoubleValue:` at `0x7ff806e5a65b`, `setIndeterminate:` at
`0x7ff806f62053`, `stopAnimation:` at `0x7ff806f6c721`, and `startAnimation:` at
`0x7ff806ff354b`. Rizin disassembly of `setDoubleValue:` confirms clamping to
the minimum and maximum ivars. `startAnimation:` sets the spinning bit and
clears hidden state. The `stopAnimation:` address is a dispatch trampoline to
the main implementation, so it is not treated as behavioral evidence.

The rewrite keeps the indeterminate style in associated state and uses Tahoe's
spinning bit for active animation. The hidden and hide-when-stopped bits control
lifecycle visibility. A repeating run-loop timer advances the spinner phase;
stop, determinate style changes, and destruction invalidate it. Drawing uses
the existing AppKit graphics context for a clamped horizontal bar and a
twelve-spoke indeterminate spinner. Incrementing compares against the remaining
range before addition, so finite extreme deltas saturate without overflowing.
`observedProgress` synchronization and Tahoe's threaded-animation preference
remain TODOs.

`AppKit/tests/nsprogressindicator.m` covers clamping, ordinary and extreme
incrementing, style
survival across start/stop, displayed-when-stopped, bezel, control size, and a
zero-delay scheduling edge case. This fixture does not claim pixel-level
reference equivalence.
