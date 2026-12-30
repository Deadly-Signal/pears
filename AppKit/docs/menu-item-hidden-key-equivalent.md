<!-- SPDX-License-Identifier: MIT -->
# NSMenuItem hidden key equivalents

`NSMenuItem.allowsKeyEquivalentWhenHidden` uses associated state and adds no
instance fields. `NSMenu` checks the flag during key-equivalent matching and
allows the matched action through its normal target and enabled-state guards.
Hidden items remain omitted from visible title lookup, and this option does not
change explicit menu action dispatch.

The Tahoe declaration comes from `ipsw class-dump` against
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). It
declares `allowsKeyEquivalentWhenHidden` and its setter. Rizin inspected the
exact `temp/extracted/AppKit` input (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`): the
getter at `0x7ff8078dbb67` dispatches through associated state, and the setter
at `0x7ff806fff239` enters the same runtime-backed storage path.

The menu fixture covers the disabled-by-default behavior, opt-in matching while
hidden, reset, and action dispatch. Keyboard-layout translation and localized
user key-equivalent overrides remain outside this slice.
