<!-- SPDX-License-Identifier: MIT -->
# NSTextField editing completion

`NSTextField` now stores its delegate weakly without adding ivars. When the
field editor reports `textDidEndEditing:`, the control calls the optional
`controlTextDidEndEditing:` delegate method, posts
`NSControlTextDidEndEditingNotification` with the field as the notification
object, and redraws to remove its caret/selection presentation. The focused
fixture checks the weak delegate API, an optional
`control:textShouldEndEditing:` veto in the current responder resignation
path, the end callback, notification name/object, and preserved user info.

This is the completion notification surface only. Text-field editing still
lacks Tahoe's field-editor ownership resolution, marked-text cleanup, formatter
validation and partial-string validation, movement-driven focus transfer, and
the complete notification ordering rules. The veto currently receives the
control as both control and editor because this implementation has no separate
field editor yet; this is a deliberate limitation rather than field-editor
parity.

## Tahoe static evidence

`ipsw class-dump` read Tahoe 26.7 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). It
confirms `NSTextField -textDidEndEditing:` and the `NSTextFieldDelegate`
relationship to `NSControlTextEditingDelegate`, including
`controlTextDidEndEditing:`. Rizin inspected the exact extracted reference
image `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). At
`-[NSTextField textDidEndEditing:]` (`0x7ff80705bfa2`), the function reads the
movement information, routes completion to the control delegate, posts the
control-text end notification, and then updates the field's ending state. The
local slice covers delegate delivery and notification publication; it does
not claim full runtime parity.
