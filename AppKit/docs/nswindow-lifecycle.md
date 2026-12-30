# NSWindow lifecycle slice

The current client gates key promotion on visibility, `canBecomeKeyWindow`,
and successful WindowServer focus. NSApplication then updates its key window,
main window, and each NSWindow's measured state flags in order. Ordering out
and closing clear those pointers and flags; `performClose:` consults
`windowShouldClose:` before teardown. Application keyboard events use the
current key window. The fixture exercises key/main transitions, delegate veto,
accepted close, and visibility cleanup.

Static reference: ipsw 3.1.764 class metadata from
`temp/dyld-local/dyld_shared_cache_x86_64h`; schema 9 records are retained in
`temp/first-window-abi.json`. The exact extracted reference image used for
Rizin is `temp/extracted/AppKit`. Tahoe 25G229 encodings are `@16@0:8` for
`NSApplication`'s `keyWindow` and `mainWindow`; `c16@0:8` for NSWindow's
`isKeyWindow`, `isMainWindow`, `canBecomeKeyWindow`, and `canBecomeMainWindow`;
`v16@0:8` for its make/resign key/main methods and `close`; and `v24@0:8@16`
for `performClose:`, `setDelegate:`. `delegate` is `@16@0:8`.

Rizin inspection of Tahoe `makeKeyWindow` at `0x7ff806ee9c09` shows a
`canBecomeKeyWindow` check followed by application coordination;
`performClose:` at `0x7ff80710439d` consults the close delegate path before
closing. `close` at `0x7ff8070afc4f` enters a separate internal close path.
NSPanel's `resignKeyWindow` at `0x7ff8070975fc` contains a conditional call
before its superclass path. These are reference control-flow observations,
not claims that the local WindowServer client reproduces all Tahoe behavior.
This slice does not restore a prior key window or reproduce NSPanel's special
condition. Local `NSPanel -resignKeyWindow` now preserves Tahoe's override
surface and forwards to the NSWindow transition; the conditional application
notification remains a TODO. No guest runtime result is claimed.
