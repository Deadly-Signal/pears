<!-- SPDX-License-Identifier: MIT -->
# NSWindow titlebar properties

NSWindow now exposes Tahoe's `titleVisibility` and
`titlebarAppearsTransparent` properties with the Tahoe enum values: visible
(0), hidden (1), and hidden when active (2). The state lives in existing
associated backend state, so adding the selectors does not change the measured
NSWindow instance layout. The first-window fixture checks defaults and both
property round trips.

Reference metadata came from `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h`; the exact disassembly artifact is
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Rizin
shows `titleVisibility` reading and writing an eight-byte slot, and the
transparent property using a signed-byte slot. The reference methods are
`0x7ff806dfd170` (title-visibility getter), `0x7ff806f78145`
(title-visibility setter), `0x7ff806debbd8` (transparency getter), and
`0x7ff806fdac92` (transparency setter). Rizin shows the visibility value
stored in NSWindow auxiliary flags. Changing transparency also updates KVO
dependencies and asks the border view to refresh; the local code currently
stores the value but does not reproduce those presentation effects.

This adds ABI-shaped state only. The local window transport does not draw a
native titlebar, so visible title, transparency, toolbar, and titlebar button
presentation remain unverified.
