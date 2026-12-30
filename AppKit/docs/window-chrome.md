<!-- SPDX-License-Identifier: MIT -->
# First-window chrome

Titled windows paint a top titlebar band after their content view. The surface
draws active/inactive neutral fills, a bottom divider, three traffic-light
indicators, and a clipped centered title. `titleVisibility` controls whether
the title appears, and transparent-titlebar state reduces the fill alpha.
Borderless windows skip this pass. The dedicated renderer in
`src/window/window_chrome.m` adds no Objective-C methods or ivars. NSWindow
tracks traffic-light press/release inside the drawn circles and dispatches the
matching close, miniaturize, or zoom action. Miniaturize/restoration and zoom
toggle state live in the existing associated window state.

Changing a window title, title visibility, or transparent-titlebar setting now
redraws the window surface when the value changes. This ensures the existing
chrome renderer sees the new state without waiting for unrelated window
activity. The first-window fixture checks title replacement and property
roundtrips; a screenshot comparison remains open.

Tahoe declarations came from `ipsw class-dump` against
`temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`. The
exact Rizin input was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`. Tahoe's
`setTitleVisibility:` at `0x7ff806f78145` updates auxiliary titlebar flags and
asks its border view to refresh; `setTitlebarAppearsTransparent:` at
`0x7ff806fdac92` changes auxiliary transparency state, updates KVO, and routes
an update through the border view. Rizin shows the former asking its border
view to handle the property and invalidating key-value dependencies. The latter
updates its transparent bit, invalidates dependent values, and asks the border
view to handle the change. This repository refreshes its window surface so
`pears_draw_window_chrome` consumes the new stored state; it does not claim
Tahoe's border-view or KVO behavior.

`ipsw class-dump` confirms `miniaturize:`, `deminiaturize:`,
`performMiniaturize:`, `zoom:`, `performZoom:`, and `isMiniaturized:`. Rizin
inspected Tahoe `performMiniaturize:` at `0x7ff807c78bcc` and `performZoom:` at
`0x7ff80709d8b5` in the exact extracted artifact above. The miniaturize path
checks the window's permission before invoking the action; the zoom path checks
its delegate before toggling the frame. The local implementation uses the same
delegate hooks and the screen's visible frame.

Traffic-light controls now redraw when the pointer enters, moves between, or
leaves a control. Hover draws the close/minimize/zoom mark; a press darkens the
control only while the pointer remains inside its target. The local pointer-
leave route clears hover before views receive tracking exits. Until AppKit
tracking rectangles are registered with WindowServer, a leave to another
process can still leave hover state uncleared. The fixture checks redraw
transitions, press/release dispatch, and drag-out cancellation; it does not
capture pixels, so actual color/mark appearance remains visually unverified.

Tahoe `NSWindow(NSEventRouting) _updateMouseMovedState` is at
`0x7ff806ee703d` in the extracted AppKit image above. `ipsw dyld a2s` confirms
the method identity, and Rizin shows it reading window mouse-move state and
iterating the window's tracking/mouse-moved registrations. This supports the
need to update chrome state on pointer transitions; it does not verify the
local traffic-light placement, symbols, or colors against Tahoe. Toolbar
integration, appearance-specific colors, and exact titlebar layout remain
open. No guest screenshot has been taken for this change.

The first-window fixture has not been rebuilt in the incomplete PureDarwin SDK
stage. No guest screenshot comparison is claimed for the title-update change.
