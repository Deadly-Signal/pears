# NSScroller core slice

`NSScroller` now has a standalone public header and implementation. Its Tahoe
ivars are declared in measured order from `sFlags` at `0x258` through
`__prefersFlushBottomAppearance` at `0x284`, leaving implementation-only drag
state in an associated value. The slice implements bounded values and knob
proportion, scroller and knob styles, arrow placement, track/knob/page hit
testing, basic drawing, page/line actions, and dragging the knob.

## Tahoe evidence

Evidence source: `temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
Disassembly artifact: `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
`ipsw class-dump` confirms the instance fields and method selectors. Rizin
inspection of `setFloatValue:` at `0x7ff807a11e5e` shows clamping and use of
the `_percent` ivar at `+0x270`; `rectForPart:` at `0x7ff806e9ab33` routes
valid part codes through the scroller implementation and returns an empty rect
for invalid parts; `hitPart` at `0x7ff8070e64aa` reads packed hit-part state.
These are static reference observations, not runtime compatibility evidence.

The method and part names were cross-checked against the public PureDarwin
`NSScroller.h` at
`/home/creitin/pearOS-XNU-Edition/third_party/PureDarwin/src/Frameworks/AppKit/NSScroller.h`.
No PureDarwin implementation code was copied into this slice.

The focused source fixture is `AppKit/tests/nsscroller.m`. Both source and
fixture compiled with PureDarwin and `-Wall -Wextra -Werror`; the fixture also
linked as a standalone executable against the just-built AppKit framework.
Parent build integration still requires compiling `src/NSScroller.m`, adding
its object to the AppKit link, and adding a registered fixture compile/link
step for `tests/nsscroller.m`. The fixture was not executed. Native overlay
animation, part-specific accessibility, legacy arrow rendering, and Tahoe
appearance metrics remain TODO.
