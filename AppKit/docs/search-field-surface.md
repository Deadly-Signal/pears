# Search field surface

`NSSearchField` subclasses `NSTextField` and keeps Tahoe's four-word subclass storage
after the measured 0x320-byte superclass instance. Search menu, recent query, delegate,
and behavior settings live in associated state so the subclass layout remains fixed.

`performSearch:` trims only for validity and recent-history storage, then dispatches
the inherited `NSControl` target/action with the original field as sender. `cancelOperation:`
clears the value and dispatches the same action once when there was text. Immediate
search mode dispatches on value changes. Search button and cancel button rectangles
remain empty until a cell-backed renderer exists; text bounds follow the inherited view
bounds so current text layout and measured frame behavior stay stable.

Reference evidence: Tahoe 26.7 x86-64 `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h`, class `NSSearchField`, reported its
0x320 superclass tail and subclass ivars at 0x320–0x32f, plus the menu/recents and
`sendAction:to:` surface. `rizin` against `temp/extracted/AppKit` confirmed
`-[NSSearchField sendAction:to:]` forwards its selector and target to `super`, and
`_updateSearchingState` toggles the `_isSearching` bit at relative offset 0x322.
These are static reference observations, not repository runtime compatibility claims.
