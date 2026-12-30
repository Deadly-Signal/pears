# Application keyboard event routing

`NSApplication.sendEvent:` now routes key-down, key-up, and modifier-change
events only to the active sheet or current key window. If the app has no key
window, a stale event-to-window association is ignored. Pointer events retain
their queued owner and continue through the existing sheet/modal gates.

The focused cross-link fixture checks that keyboard events are redirected to
the active sheet and that a queued key event is dropped after the last key
window resigns. The fixture is source/build evidence; it has not been run in a
guest.

Tahoe static evidence uses
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` identifies `-[NSApplication sendEvent:]` at
`0x7ff807a768dc`. Rizin inspection of that method shows the event-observer
handoff and subsequent event-type routing, but does not prove the exact
repository fallback policy above. That policy is based on the AppKit key-window
contract and remains runtime-unverified.
