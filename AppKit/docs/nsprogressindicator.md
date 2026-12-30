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
twelve-spoke indeterminate spinner. Timer ticks use a 1/240-second scheduling
floor while `animationDelay` retains the requested value; this prevents tiny
delays from flooding the current run loop. Changing the delay replaces the live
timer without resetting phase or visibility. The floor is a repository safety
policy, not a claim of Tahoe cadence equivalence: the Tahoe setter disassembly
only stores the requested delay in its ivar. Determinate normalization uses
extended precision so finite endpoints spanning the full double range do not
overflow before clamping. Incrementing compares against the remaining range
before addition, so finite extreme deltas saturate without overflowing.
`usesThreadedAnimation` is stored out of line, preserving the Tahoe instance
layout. When enabled, a dispatch-source timer runs away from the UI thread and
posts each animation update to the main queue; changing the preference while
running swaps schedulers without changing indeterminate style, spinner phase,
or visibility. When disabled, the common-mode run-loop timer is used. This
provides a threaded scheduling path, but does not claim Tahoe's cadence, power,
or display-link equivalence.

`observedProgress` observes `fractionCompleted` and `indeterminate` using a
private context. Replacing or clearing the progress removes both observation
registrations, and deallocation unregisters before releasing the progress. Each
change clamps the fraction to `[0, 1]`, maps it to the indicator's `0...100`
range, and follows the progress object's determinate state. The range is reset
when a new progress object is attached, and callbacks from an old object are
ignored. The fixture switches the scheduler while the spinner is running and
checks the preference state without changing its indeterminate property.

Tahoe's `setObservedProgress:` at `0x7ff8079d6bb8` registers observations for
`fractionCompleted` and `indeterminate`, then removes them from the previous
object. `_updateStateFromObservedProgress` at `0x7ff8079d6aa0` reads the
progress's indeterminate state and fraction, sets the indicator's range to
`0...100`, and multiplies the fraction by 100 before updating the value. These
addresses were obtained with `ipsw class-dump` from the Tahoe cache and checked
with Rizin on the extracted AppKit artifact identified above.
`usesThreadedAnimation` at `0x7ff806e4f911` forwards its getter to the
out-of-line `_configuration` object; `setUsesThreadedAnimation:` at
`0x7ff806ff34a5` compares, writes, and publishes the configuration value.
`setIndeterminate:` at `0x7ff806f62053` likewise updates the configuration
before refreshing derived state. These are reference control-flow facts, not
proof of the local scheduler's runtime behavior.

Evidence inputs and captured outputs:

| Artifact | SHA-256 |
| --- | --- |
| `temp/dyld-local/dyld_shared_cache_x86_64h` | `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3` |
| `temp/extracted/AppKit` | `398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646` |
| `temp/tahoe-nsprogressindicator-ipsw.txt` | `03e7ffb6c792fce21c92061d1cf76c56ae047aaf8efd3006b4fb6322a1e27487` |
| `temp/rizin-nsprogress-set-observed.txt` | `8e907e9bb8cd627434b05af17c1a7765bdd32a5c126af181c0b0d3d289843dab` |
| `temp/rizin-nsprogress-update-observed.txt` | `adc872c4b157bdab5630caa9cd17ef35002e3273f08368b7286fb315a4f2297d` |
| `temp/tahoe-nsprogressindicator-current.txt` | `03e7ffb6c792fce21c92061d1cf76c56ae047aaf8efd3006b4fb6322a1e27487` |
| `temp/rizin-nsprogress-draw.txt` | `6627c6e6d717d9dca176ecfadc80aa6586ccd86971d77f894fa4130920bc12ad` |
| `temp/rizin-nsprogress-animate.txt` | `26b306b1e623d08fb006447034f77e4466afef189bae834b56b60e8afb40163c` |
| `temp/rizin-nsprogress-delay.txt` | `3ceef77c0b6ed3cd8b6fd2744e214db63c11d2a2cbf220e418b542075bfc8839` |
| `temp/rizin-nsprogress-start-current.txt` | `7a5b4ce78073ebadfb684850637d191d2f674b66947cd5e4932d6d1405d61e1a` |
| `temp/rizin-nsprogress-setmax-current.txt` | `782fbe4ee41b34400b57970d59acdf4788cbb04da241b4061ed2146f0976c5f2` |

`AppKit/tests/nsprogressindicator.m` covers clamping, ordinary and extreme
incrementing, full-range finite endpoints, style survival across start/stop,
displayed-when-stopped, bezel, control size, zero and subnormal-delay scheduling
edges, observed-progress initial and
live updates, replacement isolation, determinate/indeterminate transitions,
and clearing observation. This fixture does not claim pixel-level reference
equivalence.
