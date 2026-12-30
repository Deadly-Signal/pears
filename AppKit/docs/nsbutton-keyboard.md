# NSButton keyboard focus

Enabled buttons now accept first-responder status and request redraws on focus
transitions. The renderer draws a focus border for the window's first responder
and a pressed fill while a supported keyboard key is down. Space, Return, and
keypad Enter arm one activation per press; auto-repeat key-down events do not
dispatch multiple actions, and key-up does not activate a disabled button.
Mouse-down also asks the owning window to focus the button before tracking.

Tahoe 25G229 x86-64h `ipsw class-dump` reports
`NSButton -becomeFirstResponder` at `0x7ff8070e3673` with encoding
`c16@0:8`. Rizin on `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`)
confirms it calls the inherited responder path before touching the control
cell and owning window. The local class keeps the inherited call and focus
redraw; the private Tahoe cell behavior is not reproduced.

`AppKit/tests/controls.m` covers responder eligibility, one activation after
repeated key-down, and disabled suppression. The fixture compiles and links in
the full framework build; no guest keyboard test has run.
