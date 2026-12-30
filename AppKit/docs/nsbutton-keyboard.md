# NSButton keyboard focus

Enabled buttons now accept first-responder status and request redraws on focus
transitions. The renderer draws a focus border for the window's first responder
and a pressed fill while a supported keyboard key is down. Space, Return, and
keypad Enter arm one activation per press; auto-repeat key-down events do not
dispatch multiple actions, and key-up does not activate a disabled or hidden
button. Hiding the button during an armed key press cancels its pending action.
Mouse-down also asks the owning window to focus the button before tracking.

Tahoe evidence comes from `temp/dyld-local/dyld_shared_cache_x86_64h`
(SHA-256 `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`).
The disassembly artifact is `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
Tahoe 25G229 x86-64h `ipsw class-dump` reports
`NSButton -becomeFirstResponder` at `0x7ff8070e3673` with encoding
`c16@0:8`. Rizin confirms it calls the inherited responder path before
touching the control cell and owning window. Tahoe's
`NSButtonCell -performClick:` is at
`0x7ff8070c5882`; its Rizin disassembly checks enabled state and updates the
pressed cell state before the action path. Tahoe does not publish NSButton
`keyDown:` or `keyUp:` overrides in this class dump. The local keyboard event
policy calls the existing action path and is not claimed as a Tahoe override.

`AppKit/tests/controls.m` covers responder eligibility, one activation after
repeated key-down, hidden-state cancellation, and disabled suppression. The
fixture compiles and links in the full framework build; no guest keyboard test
has run.
