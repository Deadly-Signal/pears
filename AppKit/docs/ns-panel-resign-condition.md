<!-- SPDX-License-Identifier: MIT -->
# NSPanel resign condition

`NSPanel -resignKeyWindow` now checks `becomesKeyOnlyIfNeeded` before the
superclass transition. When set, it dispatches `endEditingFor:self` if the
receiver implements that hook, then always calls `super`. A focused panel
fixture verifies the conditional call and sender identity. The local
`NSWindow endEditingFor:` routes a matching field editor through ordinary
first-responder resignation. Full marked-text cleanup, editor ownership
resolution, and control commit callbacks remain narrower than Tahoe's path.

## Tahoe evidence

The cache input is Tahoe 26.7 x86-64h
`temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
`ipsw class-dump` reports `-resignKeyWindow` at `0x7ff8070975fc` and
`-becomesKeyOnlyIfNeeded` at `0x7ff807097651`.

Rizin inspected the exact extracted reference artifact
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. The
resignation body checks `becomesKeyOnlyIfNeeded`; on true it sends
`endEditingFor:` with `self`, then invokes `objc_msgSendSuper2` for the
superclass resignation. These observations describe the reference control
flow, not runtime equivalence of the local field-editor behavior. The exact
window method begins at `0x7ff806f88fa7`; Rizin shows it starts from `_fieldEditor`
and resolves the active editor before cleanup.
