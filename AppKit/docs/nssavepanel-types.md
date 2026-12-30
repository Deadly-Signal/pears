<!-- SPDX-License-Identifier: MIT -->
# NSSavePanel file types and extensions

`currentExtension` now reads the selected content type's
`preferredFilenameExtension`, with a fallback to an allowed extension typed in
the name field. Setting `nameFieldStringValue` matches allowed extensions
without case sensitivity and updates `currentContentType`. Assigning `finalURL`
adds the selected type's extension when it is missing, replaces an unsupported
extension when `allowsOtherFileTypes` is false, and preserves an allowed or
explicitly permitted extension. State uses the existing Tahoe ivars; no
instance fields were added.

Static reference evidence is Tahoe 26 build 25G229 x86-64h from
`temp/dyld-local/dyld_shared_cache_x86_64h`, class-dumped with `ipsw`. The
exact Rizin input was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Rizin at
`setNameFieldStringValue:` (`0x7ff807e6babe`) shows filename cleanup, extension
to allowed-type lookup, and a current-content-type update. The
`currentExtension` implementation at `0x7ff807e6a888` consults the selected
type and extension state. The repository slice covers type matching and final
URL extension policy; Tahoe's private invalid-character cleanup, save-service
validation, modal UI, coordination, and security-scoped URL handling remain
incomplete.

`AppKit/tests/nssavepanel.m` covers case-insensitive type matching, selected
extension defaults, final URL completion/replacement, and `allowsOtherFileTypes`.
It is cross-compiled with PureDarwin; it has not been guest-run.
