<!-- SPDX-License-Identifier: MIT -->
# NSToolbar customization state

`NSToolbar` now exposes Tahoe's user-customization, display-mode customization,
and autosave properties without adding instance variables. Configuration saves
store the ordered item identifier array and selected identifier in
`NSUserDefaults`; the autosave name defaults to the toolbar identifier. Setting
`itemIdentifiers` replaces ownership cleanly, and restoring a named
configuration validates its plist-compatible values before applying the
delegate's allowed-item rules.

The delegate's allowed, default, and selectable identifier hooks remain the
source for item admission and the default-item view. `runCustomizationPalette:`
now opens a local nonmodal panel listing allowed identifiers; its buttons add
missing items or remove present items through the public toolbar mutation
methods. The panel refuses to open when user customization is disabled and
tracks its lifetime through `customizationPaletteIsRunning`. It moves focus
to the first action and links add/remove buttons with Done in a cyclic key-view
loop. After a toggle rebuilds the controls, focus returns to that item's new
row. This is a local entry and editing path, not a claim of Tahoe visual or
interaction parity.
Display-mode customization is stored but display-mode values are not yet
serialized.
The defaults key prefix is local (`NSToolbar.Configuration.`); Tahoe's
`NSSynchronizedDefaults` and cross-process observation are not reproduced.

## Tahoe evidence

The source cache was
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). The
exact disassembly input was `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` confirms `autosavesConfiguration`, both customization
properties, `configurationDictionary`, `saveConfigurationUsingName:`, and
`setConfigurationUsingName:`. It reports the 144-byte toolbar instance and
stores `_currentItemIdentifiers` at offset `0x20`, the selected identifier at
`0x38`, and flags at `0x88`.

Rizin on the exact extracted image confirms `autosavesConfiguration` reads bit
2 at `0x88` (`0x7ff806e9cf2e`). `setAutosavesConfiguration:` toggles that bit
and starts or stops autosave observation (`0x7ff806e9c108`).
`setAllowsUserCustomization:` toggles bit 0 and also updates the context-menu
and observation state (`0x7ff806e9c30c`). The configuration methods are
`configurationDictionary` (`0x7ff806ecee36`),
`saveConfigurationUsingName:` (`0x7ff806ecec87`), and
`setConfigurationUsingName:` (`0x7ff806e9cf53`). The palette getter is at
`0x7ff806ea0bd5`; it reads the customization-running bit at `0x89` bit 5.
`runCustomizationPalette:` at `0x7ff80703436a` rejects nil, disabled, and
already-running requests, begins toolbar-view customization, creates an
`NSToolbarConfigPanel` with the toolbar, and stores it at offset `0x58`. This
is static ABI and disassembly evidence, not repository runtime compatibility.
`NSToolbarView.layout` at `0x7ff806ed399a` calls its key-loop recalculation
helper after laying out item viewers. The repository explicitly links its
palette controls because the local panel is a separate `NSWindow`; that link
strategy is a pearOS implementation detail.

`AppKit/tests/toolbar.m` covers the flags, autosaved ordering/selection, named
save and restore, delegate filtering, existing validation behavior, and the
disabled-customization entry guard without opening a window. The panel itself
requires a WindowServer fixture and is not covered by that guard check. The
fixture cross-links with the framework; no guest was booted.
