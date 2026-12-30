<!-- SPDX-License-Identifier: MIT -->
# Screen and view-controller slice

The single-display `NSScreen` implementation reads dimensions through the
shared WindowServer connection. Its Tahoe `_state` field starts at offset 8
and has extent `0x130`; storing 38 `unsigned long long` words preserves the
reference field alignment and class extent while keeping the unknown state
opaque. The screen now exposes the sRGB color space used by the current
8-bit BGRA surface path. Multi-display enumeration and work-area reservations
remain unavailable from the current WindowServer client API.

`NSViewController` declares `_topLevelObjects` as `NSArray *` and `_editors`
as `NSPointerArray *`, matching the Tahoe type encodings without changing
their offsets. `view` now uses overridable `loadViewIfNeeded` and `loadView`
methods. A subclass can lazily install its view; clearing `view` permits a
later load. The base loader creates an empty view for the no-nib path.
Loading named nibs and the Tahoe controller containment/appearance machinery
remain TODOs.

Reference evidence comes from Tahoe 26 build 25G229 x86-64h, using
`temp/dyld-local/dyld_shared_cache_x86_64h` with `ipsw class-dump`. The
NSViewController `loadView` implementation at `0x7ff806e1c24c` reads `view`
at offset `0x40` and `__privateData` at `0x68`; `setView:` at
`0x7ff806e2a279` updates the view under a lock. NSScreen `frame` at
`0x7ff8072e0000` copies a 32-byte CGRect returned by the screen geometry
helper. Rizin inspected those addresses in the extracted artifact
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).

The pre-change repository comparison artifact was
`AppKit/build/abi-pass-current-layout/AppKit.framework/Versions/C/AppKit`
(SHA-256
`0b32a916b5e7a08d78f57c5dbb53942e851e71f8c351909c2f43c06f02f25528`). It
showed correct class extents but an alignment mismatch for NSScreen `_state`
and pointer-only type encodings for the two NSViewController collection
fields. This is input evidence for the source corrections above, not a
comparison of the post-change framework binary. The `screen` and
`view_controller` fixtures cover sRGB screen metadata and view-loader
override/reload behavior; the full framework build must be refreshed to
record final binary ABI results.
