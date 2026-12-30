<!-- SPDX-License-Identifier: MIT -->
# NSPopUpButton interaction

Keyboard Up/Down now moves through the menu's selectable items and stops at
the ends. Disabled items, hidden items, and separators are skipped. Selection
updates the button title and, when `altersStateOfSelectedItem` is enabled,
clears the prior item state and marks the new item on. `performClick:` asks
the menu to begin logical tracking with the selected or first selectable item;
it does not claim that a menu surface was presented.

Tahoe 26 build 25G229 metadata came from `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). Rizin
inspected the exact extracted AppKit at
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). The
reference `moveUp:` (`0x7ff8075548a8`) and `moveDown:` (`0x7ff807554838`)
read the selected index and forward a directional selection command.
`performClick:` (`0x7ff8075547c8`) forwards into the popup implementation;
`selectItemAtIndex:` (`0x7ff80700030e`) gets the indexed item and forwards to
`selectItem:`. These shapes informed the implementation; local popup painting
and complete native tracking are not established by this static evidence.

The focused fixture covers skipped items, keyboard navigation, state changes,
logical open/cancel state, and disabled clicks. Native popup rendering,
pointer tracking, modifier behavior, and action dispatch after a chosen menu
item remain open.
