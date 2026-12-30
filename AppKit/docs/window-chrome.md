<!-- SPDX-License-Identifier: MIT -->
# First-window chrome

Titled windows now paint a top titlebar band after their content view. The
surface draws active/inactive neutral fills, a bottom divider, three traffic
light indicators, and a clipped centered title. `titleVisibility` controls
whether the title appears, and transparent-titlebar state reduces the fill
alpha. Borderless windows skip this pass. The dedicated renderer in
`src/window/window_chrome.m` adds no Objective-C methods or ivars. NSWindow
tracks traffic-light press/release inside the drawn circles and dispatches the
matching close, miniaturize, or zoom action. Miniaturize/restoration and zoom
toggle state live in the existing associated window state.

Tahoe declarations came from `ipsw class-dump` against
`temp/dyld-local/dyld_shared_cache_x86_64h`. The exact Rizin input was
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Tahoe's
`setTitleVisibility:` at `0x7ff806f78145` updates auxiliary titlebar flags and
asks its border view to refresh; `setTitlebarAppearsTransparent:` at
`0x7ff806fdac92` changes auxiliary transparency state, updates KVO, and routes
an update through the border view. The local renderer is an independent
surface implementation; those disassemblies do not establish visual parity.

`ipsw class-dump` confirms `miniaturize:`, `deminiaturize:`,
`performMiniaturize:`, `zoom:`, `performZoom:`, and `isMiniaturized:`. Rizin
inspected Tahoe `performMiniaturize:` at `0x7ff807c78bcc` and `performZoom:` at
`0x7ff80709d8b5` in the exact extracted artifact above. The miniaturize path
checks the window's permission before invoking the action; the zoom path checks
its delegate before toggling the frame. The local implementation uses the same
delegate hooks and the screen's visible frame.

Appearance-specific colors, hover/pressed indicator states, toolbar integration,
and exact Tahoe titlebar layout remain open. No guest screenshot has been taken
for this change.
