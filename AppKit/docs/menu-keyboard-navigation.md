<!-- SPDX-License-Identifier: MIT -->
# NSMenu keyboard navigation

The visible menu view now moves selection with Up and Down, skipping disabled
items and separators and wrapping at the ends. Home and End select the first
and last enabled visible nonseparator row, skipping unavailable boundary rows.
Return, keypad Enter, and Space activate through
`NSMenu.performActionForItemAtIndex:`. Right opens a selected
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
Because popup rows are a snapshot, a type-ahead match is checked again against
the live menu after reading its title. A row removed during that lookup is
skipped, and a following live match can still be selected.

The menu tracking view dismisses its popup after the pointer leaves its
window. It waits while a highlighted submenu is tracking outside the parent
window; pointer re-entry cancels that pending dismissal. If the child popup
later exits without re-entering the parent, the repeating exit check closes
the abandoned parent too. This avoids tearing down the menu chain while the
pointer crosses from a parent popup into its child.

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
`ipsw class-dump` and `ipsw dyld a2s` resolve `-[NSMenu cancelTracking]` to
`0x7ff806fef48b`; Rizin shows the public method tail-calls the private menu
tracking cancellation implementation. This confirms the cancellation entry
used here, not Tahoe's pointer-exit policy for repository popup windows.
`NSMenu.setSupermenu:` is at `0x7ff806da4ea0`; Rizin confirms its direct
hierarchy-slot write. Schema 9 records `supermenu` as `@16@0:8` and
`setSupermenu:` as `v24@0:8@16`. These findings support the existing menu and hierarchy
surface. Home and End use hardware key codes 115 and 119; no private Tahoe
Home/End dispatch entry is claimed. The navigation, activation, and type-ahead
behavior here is local implementation behavior; no Tahoe guest comparison is
claimed. The checked-in Tahoe `-[NSMenu indexOfItemWithTitle:]` entry is at
`0x7ff806dbdceb`; the existing key-equivalent implementation is at
`0x7ff807090003`. Rizin inspection confirms that key-equivalent handling checks
event type, modifiers, and matching candidates. These reference methods do not
establish the local 750 ms prefix policy or stale-snapshot behavior.

The menu fixture covers wraparound selection, Home/End boundary selection,
disabled/separator skipping, submenu entry and Left return, Escape
cancellation, Return/Space action dispatch, multi-character prefix search,
idle-time prefix reset, removal of a row from a title getter during prefix
search, and pointer exit dismissal for both a standalone popup and a
parent/child popup chain. It has no guest comparison.
