<!-- SPDX-License-Identifier: MIT -->
# NSAccessibilityElement attributes

NSAccessibilityElement now stores its children, navigation-order children,
help, role description, and value properties through Objective-C associated
state. This preserves Tahoe's zero-ivar, eight-byte instance layout. Array and
string properties copy on assignment; accessibility value retains its object.
The fixture covers each round trip alongside the existing parent, frame, role,
label, and title values.

The element now exposes Tahoe's mutable `accessibilityElement`,
`accessibilityFrameInParentSpace`, and `accessibilityActivationPoint` surface.
The element flag defaults to true. If no parent-space frame is supplied, this
implementation reports the existing accessibility frame; if no activation
point is supplied, it reports the frame center. Explicit values remain
independent of later frame changes. These defaults are local fallback behavior,
not a claim about Tahoe's full accessibility attribute resolution.

Reference declarations came from Tahoe build 25G229 x86-64h using
`ipsw class-dump` against `temp/dyld-local/dyld_shared_cache_x86_64h`. The
disassembly artifact was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Rizin
shows the `accessibilityChildren`, `accessibilityHelp`,
`accessibilityRoleDescription`, and `accessibilityValue` getters forwarding
their attribute keys to `_NSAccessibilityGetObjectValueForAttribute`. The
local associated-value implementation matches the property surface but does
not reproduce the full system accessibility bridge or automatic parent-child
synchronization.

For the additional properties, Tahoe's schema 9 records the exact x86-64h
encodings: `accessibilityFrameInParentSpace` returns
`{CGRect={CGPoint=dd}{CGSize=dd}}`, its setter takes that same structure,
`accessibilityActivationPoint` returns `{CGPoint=dd}`, its setter takes that
structure, and `isAccessibilityElement` / `setAccessibilityElement:` use
signed-char `c` values. `ipsw class-dump` and schema 9 agree. Rizin on this
exact AppKit image shows the frame and point accessors calling the shared
rect/point attribute helpers; the element getter passes a true default to
`_NSAccessibilityIsAccessibilityElementBase`, and its setter associates the
chosen boolean. The local code stores those values out of line and uses the
documented fallback defaults above. The Tahoe cache used for this comparison
has SHA-256 `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
