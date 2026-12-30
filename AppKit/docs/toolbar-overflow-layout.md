<!-- SPDX-License-Identifier: MIT -->
# NSToolbar overflow layout

`NSToolbar.visibleItems` now filters hidden items and computes a fitting set
when its internal available-width handoff has a finite value. It removes the
lowest-priority ordinary item first, breaking ties from the trailing edge,
keeps flexible-space entries in order, and exposes the clipped set and overflow
presence through private layout helpers. `NSToolbarItem` uses its existing
min/max size storage and adds Tahoe visibility priority and hidden state
without changing instance layout. Item widths use a custom view's frame when
available, then a stable label/image estimate bounded by min/max size.

`NSWindow.toolbar` supplies the content width when attached and after frame
resizes. A private `PearsToolbarView` in `NSToolbar.m` lays out current
`visibleItems` inside an out-of-line window content host. It handles custom
item views, generated buttons, separators, fixed spaces, and flexible spaces.
Toolbar height follows the tallest visible custom view (including minimum
size) with an 8-point inset and 38-point minimum/default. Replacing the
document view keeps the toolbar attached, and removing the toolbar restores
the document view as the window content root. `toolbar.m` covers resizing,
document replacement and removal, toolbar replacement, and a nil document
view; the fixture has not run in the current incomplete SDK stage.

When clipping removes ordinary items, the strip reserves 30 points for an
overflow button and includes the clipped items in a popup menu. Each
`NSToolbarItem` lazily builds a `menuFormRepresentation` from its label/title,
target, action, and enabled state; callers can supply a custom representation.
The overflow menu copies the representation into the popup, associates each
entry with its toolbar item, retains action/target and enabled state, and
omits boundary separators. The popup is rebuilt when opened so current clipped
items and item state are used. The fixture checks button presence in a narrow
window and routes a custom overflow representation through its action. This
local menu path does not reproduce Tahoe's item viewer, transition animation,
customization, or key-view loop.

The private strip exposes the standard toolbar accessibility role and an
overflow-button child only while items are clipped. Its overflow button is a
dedicated control with a button role and the readable label “More toolbar
items”. The enclosing `NSWindow` automatic key-view traversal includes that
button when it is present and removes it from the cycle after the toolbar
grows. These attributes describe the local control tree; no VoiceOver guest
check has run.

## Tahoe evidence

Static evidence came from
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
the matching extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `NSToolbarItem` min/max size, visibility-priority,
hidden, and visible APIs, plus `NSToolbar.visibleItems`. Rizin inspection
covered `NSToolbar.visibleItems` at `0x7ff806f2e5e2` and
`NSToolbarItem.visibilityPriority` at `0x7ff806ebecc2`. The method bodies
confirm that Tahoe's visible-item result is sourced through its toolbar view
and that visibility priority is held in item auxiliary state. These are
reference findings; this repository implementation remains unverified against
a built binary or guest runtime.

For overflow representations, `ipsw class-dump` identifies
`NSToolbarItem.menuFormRepresentation` and
`_menuFormRepresentationForOverflowMenu`. `ipsw dyld a2s` resolves the former
to `0x7ff806fd997a` and the latter to `0x7ff807bf2d7c` in this same cache.
Rizin shows `menuFormRepresentation` retaining a generated representation
when one is absent; the private overflow accessor tail-calls that public
representation path. The repository synthesizes local representations from
its existing item fields and does not claim equivalent internal caching or
overflow presentation.

The window toolbar accessors are `NSWindow.toolbar` at `0x7ff806df2643` and
`setToolbar:` at `0x7ff807c94dbe`; `NSToolbarView.setFrameSize:` is
`0x7ff806ecc9ac`. Rizin inspection of Tahoe `NSToolbarView.layout` at
`0x7ff806ed399a` resolves to the private layout path that tiles item viewers
and recalculates the key-view loop using toolbar view bounds and state. This
supports the bounds-driven strip strategy, but does not establish runtime
equivalence: this implementation is a private repository view and does not
reproduce Tahoe's private item-viewer classes, native overflow menu, drag
customization, key-view loop, or animation behavior.

The same class dump reports `accessibilityRoleAttribute`,
`accessibilityOverflowButtonAttribute`, and
`accessibilityIsOverflowButtonAttributeSettable`. Rizin confirms the role
method at `0x7ff807c425d4` returns the toolbar role constant, the overflow
attribute at `0x7ff807c425e4` returns an unignored clipping indicator only
while visible, and the settable query at `0x7ff807c42615` returns false. The
local strip follows this shape with its repository overflow button; the local
button label and role are not a claim about Tahoe's internal item viewer.
