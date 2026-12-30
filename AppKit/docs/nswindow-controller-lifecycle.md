<!-- SPDX-License-Identifier: MIT -->
# NSWindowController lifecycle slice

`windowIfLoaded` and `isWindowLoaded` read only the cached window and never
trigger loading. Accessing `window` calls the overridable `loadWindow`; the
base implementation guards reentry, creates an in-memory window, connects the
content controller, marks the load complete, and calls `windowDidLoad` once.
An allocation failure clears the in-progress bit so a later access can retry.
`setContentViewController:` clears or installs the window's content view, and
replacement windows receive the current controller view. `close` closes the
cached window; if none is cached it resolves `self.window`, matching Tahoe's
lazy path without closing the newly loaded window in the same call.
`showWindow:` asks the lazy `window` property for a window and orders it
forward.

Tahoe 26 build 25G229 selector and type metadata came from ipsw on
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). Rizin inspected
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`loadWindow` at `0x7ff806f6276b` checks an in-progress flag and existing window;
`setContentViewController:` at `0x7ff806fdad6b` performs additional state and
window-controller coordination; `isWindowLoaded` at `0x7ff806ec783e` reads
controller load state. `windowDidLoad` at `0x7ff806f670d8` is an empty base
hook. The local no-nib fallback does not reproduce nib/storyboard, document,
segue, or private observation behavior.

Rizin inspected Tahoe `-[NSWindowController close]` at `0x7ff807111de2`.
When `_window` is nonnull it tail-dispatches `-[NSWindow close]`; when nil it
dispatches `-[NSWindowController window]`, invoking the lazy getter. The method
does not read `shouldCloseDocument` or call a controller/document delegate.
Delegate approval is handled by other close paths such as
`-[NSWindow performClose:]`; it is outside this controller selector's observed
behavior.

The focused fixture checks that closing an unloaded controller triggers one
lazy load, that closing a loaded controller forwards once to its window, and
that repeated access, content-controller installation/removal, and window
replacement preserve state. These are source and cross-link checks; no guest
runtime result is claimed.
