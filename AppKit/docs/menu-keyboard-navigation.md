<!-- SPDX-License-Identifier: MIT -->
# NSMenu keyboard navigation

The visible menu view now moves selection with Up and Down, skipping disabled
items and separators and wrapping at the ends. Return, keypad Enter, and Space
activate through `NSMenu.performActionForItemAtIndex:`. Right opens a selected
submenu. Left closes a submenu and restores its parent's highlighted item;
Escape closes the currently focused menu. Submenu ownership follows
`NSMenuItem.submenu` and the non-owning `NSMenu.supermenu` relationship.
Plain printable key-downs select enabled visible items by case-insensitive
title prefix. Repeated single-character input cycles through matches, and the
prefix clears after 750 ms without another printable key. The event provider's
translated characters are used when present; this WindowServer client currently
supplies hardware key codes, so the fallback covers US ANSI letters and digits.
Space extends a nonempty prefix for titles with internal spaces; with an empty
prefix it activates the current selection. Command, Control, Option, and
Function-modified keys do not enter the prefix.

Tahoe static evidence uses `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and
`temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` printed `NSMenu.performKeyEquivalent:` at `0x7ff8070f450c`,
but `ipsw dyld a2s` resolves that address to
`-[NSMenu popUpMenuPositioningItem:atLocation:inView:]`; that association is
rejected. The schema 9 method record points `performKeyEquivalent:` at
`0x7ff807090003`, and both `ipsw dyld a2s` and Rizin resolve that exact address
to `-[NSMenu performKeyEquivalent:]`. Its disassembly shows event-type and
modifier checks, command-key item matching, and delegate fallback.
`NSMenu.setSupermenu:` is at `0x7ff806da4ea0`; Rizin confirms its direct
hierarchy-slot write. Schema 9 records `supermenu` as `@16@0:8` and
`setSupermenu:` as `v24@0:8@16`. These findings support the existing menu and hierarchy
surface. The navigation, activation, and type-ahead behavior here is local
implementation behavior; no Tahoe guest comparison is claimed.

The menu fixture covers wraparound selection, disabled/separator skipping,
submenu entry and Left return, Escape cancellation, Return/Space action
dispatch, multi-character prefix search, and idle-time prefix reset. It remains
uncompiled because the available PureDarwin stage lacks a complete SDK. The
type-ahead path has no guest comparison.
