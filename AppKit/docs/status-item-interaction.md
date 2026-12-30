<!-- SPDX-License-Identifier: MIT -->
# Status item interaction slice

`NSStatusItem` keeps its measured Tahoe ivars unchanged. Target references use
an out-of-line weak-to-weak map, so assigning a target does not retain it and
destroyed targets cannot become dangling pointers. `performClick:` checks the
item's enabled and visible state, opens its menu when present, and otherwise
sends the configured one-argument action to a live responsive target.

When the status item already has a button view, `setTarget:`, `setAction:`, and
`setMenu:` also forward to that button. The button's mouse tracking can then
dispatch clicks through the configured target, action, or menu. The cross-link
fixture installs a small button probe and checks the forwarding. Creating a
real status-bar button and routing WindowServer events to it remain outside
this slice.

Static reference input is the Tahoe 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`. The
exact disassembly input is `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
The Tahoe `popUpStatusItemMenu:` selector is present at `0x7ff807a6e200` in
that image. Rizin shows it
obtaining the status button frame and routing the popup through
`NSStatusBarButtonCell`. Tahoe's `setTarget:` (`0x7ff807a6d88f`) and
`setAction:` (`0x7ff807a6d713`) retrieve the status button and forward the
corresponding values. `setMenu:` (`0x7ff807a6dddf`) assigns the menu and
updates the button. This implementation forwards those values to an existing
button view. Direct programmatic clicks still use the repository's logical
`NSMenu` popup state and select the first enabled visible entry. It does not
create status-bar buttons or implement status-bar rendering and event-driven
menu tracking; `NSMenu` records tracking state but does not run an event loop.

Evidence commands:

```sh
ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSStatusItem --re -V
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff807a6e200; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff807a6d88f; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff807a6d713; af; pdf' temp/extracted/AppKit 2>/dev/null
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff807a6dddf; af; pdf' temp/extracted/AppKit 2>/dev/null
```
