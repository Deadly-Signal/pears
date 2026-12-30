# NSTextField input slice

`NSTextField` now accepts the first responder when editable or selectable,
implements Tahoe's `selectText:` entry point, tracks UTF-16 selection ranges,
sets a caret on mouse-down and extends selection while dragging, replaces
selected text, and supports backward/forward deletion plus arrow, Home, End,
and Command-A selection. It also retains and renders attributed placeholder
strings. Deletion preserves composed Unicode characters.
The current renderer paints the selection and a caret for the focused field.

`doCommandBySelector:` now offers each selector to the optional
`control:textView:doCommandBySelector:` delegate hook first, then handles
single-line movement, selection extension, select-all, deletion, newline
commit, and Tab/Shift-Tab focus traversal. `keyDown:` routes its supported
hardware keys through this command surface. Since no independent `NSTextView`
field editor exists yet, the field itself is passed as the delegate's text-view
argument. Unsupported selectors go to `NSResponder`'s command handler.

Text input can be delivered through `insertText:`. The server event transport
currently carries key codes and modifier flags but no text-composition payload,
so keyboard layout translation, marked text, and IME delivery remain open. The
field wraps multiline strings with CoreText and honors `maximumNumberOfLines`;
the `lineBreakStrategy` property is stored, but its strategy flags still need
mapping to CoreText's typesetter options.

The focused field now accepts printable US ANSI virtual keys with Shift and
Caps Lock casing, handles Backspace/Delete through the existing composed-
character-safe ranges, and commits Return by resigning through the window,
posting text-end/change notifications, and sending the control action. Command,
Control, Option, and Function modified printable keys are passed through. This
is a first keyboard path; it does not replace the field editor or support
non-US layouts, dead keys, marked text, or IME composition. The local
WindowServer client provides key codes and modifier flags without the text
strings that Tahoe's field-editor path receives.

`NSWindow.endEditingFor:` now falls back to its active first responder when no
separate field editor exists. After a successful responder transition it sends
`textDidEndEditing:` to the associated control and fires its configured action.
A field editor that implements `unmarkText` is asked to clear its marked text
before the transition. A failed resignation sends neither end callback nor
action. This covers cleanup hooks and local text-field commit, but there is
still no marked-text input or full field-editor bridge.

Tahoe's `NSTextField -selectText:` selector and encoding were confirmed in the
25G229 x86-64h dyld shared cache with `ipsw class-dump` (`v24@0:8@16`). Rizin
disassembled `0x7ff806f88eb0` in `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`) and
confirmed the method gates on field editability/selectability and asks its
window to make the field first responder. Tahoe's `NSTextView -keyDown:` at
`0x7ff806fad3ac` and `-insertText:` at `0x7ff806fb1503` were identified by
`ipsw class-dump`, cross-checked with `ipsw dyld a2s`, and disassembled with
Rizin in the exact extracted AppKit image (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`). The
cache used was `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). Those
methods show Tahoe's text-view key dispatch and insertion/replacement paths;
they do not establish runtime parity for this ANSI fallback. The Objective-C
fixture in `AppKit/tests/nstextfield.m` covers selection replacement,
surrogate/composed-character-safe deletion, key navigation, modifier-aware
printable insertion, text change/end callbacks, Return action dispatch, and
the noneditable guard. The current input source and fixture compile individually
with warnings as errors against the local PureDarwin SDK overlay. The full
framework cross-link and guest run are not claimed.

For selector dispatch, Tahoe `NSTextView -doCommandBySelector:` is at
`0x7ff8070772ed`, and `NSResponder -doCommandBySelector:` is at
`0x7ff8070c5379` in the same exact cache and extracted AppKit artifacts. Rizin
shows the text-view method checking its shared-data command hook and falling
back to its superclass; the responder method contains the general command
dispatch path. This supports the delegate-first and superclass-fallback shape
implemented here, but does not prove identical key bindings or editor
behavior. `ipsw class-dump --proto '^NSControlTextEditingDelegate$'` also
confirms Tahoe's signed-char `control:textView:doCommandBySelector:` hook.
The fixture checks delegate consumption, fallback movement, selection
extension, Option-arrow word movement, and Command-arrow line boundaries.

Tahoe `NSWindow.endEditingFor:` is at `0x7ff806f88fa7` in the same extracted
AppKit image. Rizin shows it matching the field editor and its delegate,
transitioning first responder, and calling `__NSClearMarkedRange` before its
remaining editor cleanup. The repository uses `makeFirstResponder:` and
control callbacks but has no marked-range support. The updated
`nswindow_sheet.m` fixture checks the local end notification and action path;
it has not been rebuilt in the incomplete SDK stage.
