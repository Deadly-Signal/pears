# NSWindow sheets

The Tahoe x86-64 `NSWindow` surface includes `beginSheet:completionHandler:`,
`endSheet:`, `endSheet:returnCode:`, `attachedSheet`, `sheetParent`, `isSheet`,
and `sheets`. Their selector encodings are recorded in
`first-window-raw-selectors.json`.

Reference evidence comes from `ipsw class-dump` of
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
Rizin disassembly of the extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). The
reference `endSheet:` trampoline supplies return code `-1000`; the explicit
return-code entry checks for a non-nil sheet and looks up the active parent and
sheet pair.

The local implementation stores relationships and copied completion handlers
in associated state, preserving the measured `NSWindow` ivar layout. It orders
the sheet front on begin and out on end, then calls the completion once after
detaching. This implements attachment bookkeeping for NSAlert and does not
provide Tahoe's modal-session scheduling, animation, or parent-window blocking.
The fixture overrides ordering to run without WindowServer.

Closing a sheet with descendants now completes the descendants before the
enclosing sheet's completion handler. This keeps callback order aligned with
the visible close chain and ensures each callback observes its direct child
already detached. The `nswindow_sheet` fixture checks child-before-parent
completion. Tahoe `NSWindow.close` is at `0x7ff8070afc4f` and
`endSheet:` at `0x7ff80709c6df` in the exact extracted AppKit image; both are
short forwarding stubs. `ipsw class-dump` confirms the selector surface and
addresses, but those stubs do not establish Tahoe's descendant completion
ordering. This is repository behavior pending runtime comparison.

Evidence artifacts: cache `temp/dyld-local/dyld_shared_cache_x86_64h` SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`;
disassembly input `temp/extracted/AppKit` SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
