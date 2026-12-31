# AppKit ivar encoding alignment

The Tahoe x86-64 cache records named private types in Objective-C ivar
encodings. This pass aligns repository declarations for `NSScrollView`,
`NSTextField`, `NSToolbar`, `NSToolbarItem`, and `NSWindowController` while
keeping the already matched offsets and instance sizes.

`NSScrollView._sFlags` now uses Tahoe's anonymous struct encoding
`{?=...}` with 64-bit `unsigned long long` storage so its measured eight-byte
extent and following offsets match. Content and scroller insets use `NSEdgeInsets`. `NSTextField` uses `NSSize` and
`NSEdgeInsets` for its cached geometry and preserves the hosting toolbar item
protocol qualification. Toolbar flags use Tahoe's `__tbFlags` and `__tbiFlags`
names; toolbar size fields use `NSSize`; `_toolbarAux` has its private class
pointer type. `NSWindowController` uses `__wcFlags`, Tahoe's `RESERVED` field
name, and a forward-declared `NSWindowControllerMoreIVars *`.

Reference evidence came from `ipsw class-dump` against
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). The
extracted reference AppKit used for disassembly is
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw dyld symaddr` resolved `-[NSWindowController close]` to
`0x7ff807111de2`; Rizin confirmed the method loads `_window` through
`_OBJC_IVAR___NSWindowController._window` before tail-dispatching the close
operation. This corroborates the reference's offset-based ivar access. The
The rebuilt repository artifact is recorded in
`AppKit/docs/first-window-abi.md`. The raw comparison finds matching memory
layouts for all 31 inventoried classes and exact ivar type encodings for 28;
only `NSBackgroundExtensionView`, `NSGlassEffectContainerView`, and
`NSGlassEffectView` retain the Swift-style empty/`?` encodings Tahoe exposes
for those classes. `NSScreen._state` now declares an oversized `_BitInt`
(304 bytes, 8-byte alignment) so clang emits Tahoe's empty type encoding while
preserving the measured offset and instance size. This is static ABI evidence,
not runtime compatibility evidence.
