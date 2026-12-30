<!-- SPDX-License-Identifier: MIT -->
# NSToolbar delegate and validation slice

`NSToolbarDelegate` now declares Tahoe's allowed, default, selectable,
insertion-policy, and custom-item factory hooks. The toolbar consults the
delegate while building its default item view, filters disallowed insertions,
applies selectable identifiers, and returns all configured items as
`visibleItems` even when disabled. `validateVisibleItems` asks each item target
for `validateToolbarItem:` or `validateUserInterfaceItem:` and updates the
item's enabled state. Without delegate answers, current items remain the
fallback, preserving the simple identifier-based toolbar behavior.

Tahoe 25G229 declarations were read with `ipsw class-dump` directly from
`temp/dyld-local/dyld_shared_cache_x86_64h`. The `NSToolbarDelegate` protocol
declares the custom item factory and allowed/default/selectable identifier
callbacks. Rizin inspected the exact extracted `temp/extracted/AppKit` image
(SHA-256 `398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`):
`_allowedItems` at `0x7ff806fd8a50` and `_defaultItems` at
`0x7ff806e9e5f0` read auxiliary configuration state; `validateVisibleItems`
at `0x7ff806f2e394` performs a validation pass and updates the toolbar view;
`visibleItems` at `0x7ff806f2e5e2` delegates to the toolbar view when present.
The repository fallback does not model toolbar view layout or sheet-specific
validation.

The focused fixture covers delegate defaults, allowed insertions, custom item
creation, disabled-but-visible items, and validation that enables or disables
an item. Basic item ordering and selection persistence are now implemented;
the format and remaining gaps are documented in
`AppKit/docs/toolbar-customization.md`. Customization UI, visible-item overflow
layout, and sheet-aware validation remain TODOs.
