<!-- SPDX-License-Identifier: MIT -->
# NSSavePanel file types and extensions

`currentExtension` now reads the selected content type's
`preferredFilenameExtension`, with a fallback to an allowed extension typed in
the name field. Setting `nameFieldStringValue` matches allowed extensions
without case sensitivity and updates `currentContentType`. Assigning `finalURL`
adds the selected type's extension when it is missing, replaces an unsupported
extension when `allowsOtherFileTypes` is false, and preserves an allowed or
explicitly permitted extension. State uses the existing Tahoe ivars; no
instance fields were added. The optional `NSOpenSavePanelDelegate` method
`panel:validateURL:error:` now guards `finalURL` assignment. A candidate is
extension-normalized first; the panel commits it only when the delegate
accepts it, and rejection leaves the previous URL and selected content type
intact. This adds no ivars and does not claim save-panel UI, error presentation,
or service coordination.

`setNameFieldStringValue:` also replaces Tahoe's observed invalid UTF-16 code
units U+0002, U+0003, U+000A–U+000D, and U+0085 with spaces before checking the
extension. The inherited save-panel setter remains a no-op for `NSOpenPanel`,
matching Tahoe's class guard. Private save-service presentation and modal
behavior remain incomplete.

Static reference evidence is Tahoe 26 build 25G229 x86-64h from
`temp/dyld-local/dyld_shared_cache_x86_64h`, class-dumped with `ipsw`. The
exact Rizin input was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Rizin at
`setNameFieldStringValue:` (`0x7ff807e6babe`) shows filename cleanup, extension
to allowed-type lookup, and a current-content-type update. The
`currentExtension` implementation at `0x7ff807e6a888` consults the selected
type and extension state. Rizin also inspected Tahoe's private
`__NSOSPStringByRemovingInvalidCharacters` at `0x7ff8079fd96d`, which replaces
the observed code units above with spaces. Save-service validation, modal UI,
coordination, and security-scoped URL handling remain incomplete.

`ipsw class-dump` confirms the optional delegate signature
`panel:validateURL:error:` as a signed-char result with an `NSError **` output.
Rizin inspected Tahoe's `+[NSSavePanel _actuallyValidateURLs:fromPanel:onDelegate:outError:]`
at `0x7ff807e73f3a`; its URL loop calls the delegate validator with the panel,
candidate URL, and error output. This supports the local callback shape, but
does not establish the unimplemented service-panel presentation flow.

`AppKit/tests/nssavepanel.m` covers case-insensitive type matching, selected
extension defaults, final URL completion/replacement, invalid-character
replacement, `allowsOtherFileTypes`, delegate acceptance, and delegate
rejection preserving the prior URL. The new callback assertions need the next
full framework cross-build; they have not been guest-run.
