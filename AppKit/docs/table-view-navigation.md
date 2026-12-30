<!-- SPDX-License-Identifier: MIT -->
# NSTableView selection and keyboard navigation

`NSTableView` selection is stored as an `NSIndexSet`, so selected rows are
unique, ordered, and bounded by the current data-source row count. Reloading
keeps valid selected indexes and drops indexes beyond the new count. Turning
off multiple selection reduces the set to its first row; disallowing an empty
selection selects row zero when rows are available. Arrow Up/Down and Home/End
move the active row. Shift extends a contiguous range when multiple selection
is enabled. Unsupported keys and command, option, or control modified keys
continue to the responder chain.

The data-source row count and selected-row state are modeled; row rendering,
delegate selection policy, table editing, and scroll-to-row presentation are
not implemented by this slice.

Tahoe evidence comes from the macOS 26.7 build 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and its
exact extracted AppKit image `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` identifies `-[NSTableView keyDown:]` at `0x7ff807101c01`,
`-[NSTableView selectRowIndexes:byExtendingSelection:]` at
`0x7ff806edd400`, and `-[NSTableView _selectRowsGoingUp:extendSelection:jumpToFirstOrLast:]`
at `0x7ff807b0247a`. `ipsw dyld a2s` independently resolves those selector
addresses. Rizin disassembly of `keyDown:` routes arrow-key cases to the
selection helpers; the helper reads the selected index set from the table's
`_selectedRows` ivar before computing the next row. This supports the API and
selection representation only, not the repository implementation's key
policy or runtime behavior.

`AppKit/tests/nstableview_keyboard.m` covers normalized and bounded selection,
empty-selection fallback, edge navigation, and shift range selection. It is
linked by `AppKit/scripts/build-responder.sh`; it has not been guest-run.
