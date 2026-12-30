<!-- SPDX-License-Identifier: MIT -->
# Status item interaction slice

`NSStatusItem` keeps its measured Tahoe ivars unchanged. Target references use
an out-of-line weak-to-weak map, so assigning a target does not retain it and
destroyed targets cannot become dangling pointers. `performClick:` checks the
item's enabled and visible state, opens its menu when present, and otherwise
sends the configured one-argument action to a live responsive target.

The Tahoe `popUpStatusItemMenu:` selector is present at `0x7ff807a6e200` in
the x86-64h AppKit image extracted from the 25G229 dyld cache. Rizin shows it
obtaining the status button frame and routing the popup through
`NSStatusBarButtonCell`. This implementation forwards to the repository's
logical `NSMenu` popup state and selects the first enabled visible entry. It
does not implement status-bar rendering, event-driven menu tracking, or the
native button-cell tracking path; `NSMenu`'s current popup model records
tracking state but does not run an event loop.

Evidence commands:

```sh
ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSStatusItem --re -V
rizin -q -e bin.strings=false -e scr.color=0 -c 's 0x7ff807a6e200; af; pdf' temp/extracted/AppKit 2>/dev/null
```
