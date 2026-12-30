<!-- SPDX-License-Identifier: MIT -->
# NSMenu action and popup state

`performActionForItemAtIndex:` now rejects out-of-range, disabled, hidden,
separator, missing-action, and unresolved-target items before dispatch. An
explicit target wins; a nil target walks the key window's first-responder chain
by pointer identity with cycle detection, then checks `NSApp`. If a logical
popup session is active, dispatch clears its highlighted item first.
The three-argument `popUpMenuPositioningItem:atLocation:inView:` updates menu
validation and records a valid initial highlight; `highlightItem:` updates the
logical selection for a member and accepts nil to clear it. Hidden, separator,
and foreign items are ignored. `cancelTracking` clears the logical session.
All state is associated, so NSMenu's six-ivar layout stays unchanged.

Tahoe declarations came from `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h`. Rizin on the exact extracted
`temp/extracted/AppKit` image (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`) shows
`popUpMenuPositioningItem:atLocation:inView:` at `0x7ff8070f450c` is a short
dispatch stub. `performActionForItemAtIndex:` at `0x7ff8070d2f6f` sets and
restores the menu's internal action flags, then calls its private dispatcher.
`highlightItem:` at `0x7ff8078c947d` forwards the item into the active menu
tracking state. These observations identify the entry points and internal
dispatch shape; they do not establish repository behavior.

The local fixture covers explicit and responder-chain action targets, direct
action guards, popup highlight changes, and cancellation. The current
WindowServer client has no menu window or pointer tracking session, so this
popup state does not render or capture user input. Visible menu tracking
remains TODO.
