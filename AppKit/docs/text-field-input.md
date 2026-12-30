# NSTextField input slice

`NSTextField` now accepts the first responder when editable or selectable,
implements Tahoe's `selectText:` entry point, tracks UTF-16 selection ranges,
sets a caret on mouse-down and extends selection while dragging, replaces
selected text, and supports backward/forward deletion plus arrow, Home, End,
and Command-A selection. It also retains and renders attributed placeholder
strings. Deletion preserves composed Unicode characters.
The current renderer paints the selection and a caret for the focused field.

Text input can be delivered through `insertText:`. The server event transport
currently carries key codes and modifier flags but no text-composition payload,
so keyboard layout translation, marked text, and IME delivery remain open. The
field wraps multiline strings with CoreText and honors `maximumNumberOfLines`;
the `lineBreakStrategy` property is stored, but its strategy flags still need
mapping to CoreText's typesetter options.

Tahoe's `NSTextField -selectText:` selector and encoding were confirmed in the
25G229 x86-64h dyld shared cache with `ipsw class-dump` (`v24@0:8@16`). Rizin
disassembled `0x7ff806f88eb0` in `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`) and
confirmed the method gates on field editability/selectability and asks its
window to make the field first responder. The
Objective-C fixture in `AppKit/tests/nstextfield.m` covers selection replacement,
surrogate/composed-character-safe deletion, key navigation, and the noneditable guard; the PureDarwin build
compiles and links it. The fixture has not been run in a guest.
