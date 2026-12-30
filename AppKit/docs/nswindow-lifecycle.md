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
This slice does not restore a prior key window. Local `NSPanel -resignKeyWindow`
now checks `becomesKeyOnlyIfNeeded`, conditionally dispatches
`endEditingFor:self`, then forwards to the NSWindow transition. The base
`NSWindow` does not yet implement the field-editor end-editing hook; details and
exact artifact evidence are recorded in [ns-panel-resign-condition.md](ns-panel-resign-condition.md).
No guest runtime result is claimed.

`NSWindow.close` now calls `endEditingFor:self` once after the close guard is
set and before attached-sheet or server teardown. This lets the current field
editor resign while its window is still intact and makes recursive close calls
from editor callbacks harmless. The focused source fixture attaches a field
editor and verifies that close requests its resignation. It has not run against
a complete SDK.

The static reference is Tahoe 25G229, cache SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`, extracted
AppKit SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`. `ipsw`
reports `close` at `0x7ff8070afc4f` and `endEditingFor:` in the method inventory,
but its printed `endEditingFor:` address `0x7ff80709c6df` resolves through
`ipsw dyld a2s` and Rizin to `endSheet:`. That selector-to-IMP association is
rejected. Rizin confirms `close` at `0x7ff8070afc4f` forwards into `_close` at
`0x7ff8070afc61`; the inspected `_close` path includes document-close
deferral. This does not establish Tahoe's field-editor ordering, so the new
local ordering is documented as implementation behavior rather than verified
reference parity.
