<!-- SPDX-License-Identifier: MIT -->
# NSOpenPanel selection policy

`NSOpenPanel.URLs` now normalizes file URLs, removes duplicate normalized
results, applies the file/directory flags, limits single-selection panels to
the first acceptable result, and applies the allowed-content extension list
to files. Existing paths are classified with `NSFileManager`; unresolved file
URLs are treated as file candidates. Allowed entries can be filename
extensions or type objects that provide `preferredFilenameExtension`.
`filenames` inherits this filtered URL result.

Reference metadata came from `ipsw class-dump` on Tahoe 26 build 25G229
x86-64h using `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). The
exact disassembly input was `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`). Tahoe
declares `URLs`, `filenames`, `canChooseFiles`, `canChooseDirectories`, and
`allowsMultipleSelection`; the first two forward to the save-panel superclass
in the inspected methods at `0x7ff807e364fe` and `0x7ff807e364c0`. The local
filtering policy is repository behavior, not a claim about those private
helpers.

The fixture covers normalization, allowed extensions, directory-only choices,
multiple selection, and empty policies. Alias resolution, Uniform Type
Identifier conformance, security-scoped URLs, and the visible file chooser
remain TODOs.
