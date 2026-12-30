<!-- SPDX-License-Identifier: MIT -->
# NSSplitView divider constraints

`minPossiblePositionOfDividerAtIndex:` and
`maxPossiblePositionOfDividerAtIndex:` now apply the optional delegate
`constrainMinCoordinate:ofSubviewAt:` and
`constrainMaxCoordinate:ofSubviewAt:` results. `setPosition:ofDividerAtIndex:`
also asks `constrainSplitPosition:ofSubviewAt:` before clamping and resizing
the adjacent panes. Non-finite delegate results are ignored. If the two
delegate limits conflict, the divider remains at its current position rather
than receiving a reversed range or an invalid pane size. The weak delegate
property type now names `NSSplitViewDelegate`; no ivars were added or moved.

Static evidence uses Tahoe 26.7 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
extracted AppKit `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms the three delegate constraint signatures and
`NSSplitView`'s min/max/set-position selectors. Rizin inspected
`minPossiblePositionOfDividerAtIndex:` at `0x7ff806ef8473`,
`maxPossiblePositionOfDividerAtIndex:` at `0x7ff806ef8905`, and
`setPosition:ofDividerAtIndex:` at `0x7ff806ef7cb8`; these methods validate
the divider index and route through delegate-aware position handling. This is
static API/control-flow evidence, not runtime parity.

The focused split-view fixture covers delegate limits, position snapping, and
clamping at both ends. It still needs the combined framework cross-build and
has not been guest-run. Divider drawing, pane autosave, overlay sidebars, and
live drag interaction remain separate work.
