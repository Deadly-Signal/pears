<!-- SPDX-License-Identifier: MIT -->
# NSBezierPath dash patterns

`setLineDash:count:phase:` owns a validated copy of its dash lengths;
`getLineDash:count:phase:` writes each requested output and copies the stored
pattern when a destination buffer is supplied. A null pattern resets count and
phase. Invalid lengths or allocation failure leave the current pattern intact.
`stroke` applies line width and dash state inside a saved CoreGraphics state,
then restores the caller's state. Dash data is copied by `copyWithZone:` and
encoded as bounded scalar bytes; decoding rejects malformed lengths, nonfinite
phases, and invalid patterns. The existing pointer, count, and phase ivars
remain in their Tahoe order.

Static reference evidence is macOS 26.7 build 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and the
exact extracted AppKit image `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` reports `_dashedLinePattern`, `_dashedLineCount`, and
`_dashedLinePhase` at offsets `0x20`, `0x28`, and `0x30`, plus the two dash
selectors. Rizin inspected Tahoe `-[NSBezierPath setLineDash:count:phase:]`
at `0x7ff8070415c9`; it allocates/reallocates the pattern storage, records
count and phase, and copies each double. `-[NSBezierPath getLineDash:count:phase:]`
at `0x7ff8076678b9` conditionally writes count and phase and copies the
stored doubles. This confirms the selector and storage shape; it does not
establish drawing equivalence.

`AppKit/tests/bezier_path.m` checks owned-copy semantics, output values,
copying, invalid-pattern rejection, and reset behavior. It has not been
guest-run. The implementation applies dashes through the current
`NSGraphicsContext`; CGContext rendering behavior has not been compared
visually against Tahoe.
