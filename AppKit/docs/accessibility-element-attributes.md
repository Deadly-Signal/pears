<!-- SPDX-License-Identifier: MIT -->
# NSAccessibilityElement attributes

NSAccessibilityElement now stores its children, navigation-order children,
help, role description, and value properties through Objective-C associated
state. This preserves Tahoe's zero-ivar, eight-byte instance layout. Array and
string properties copy on assignment; accessibility value retains its object.
The fixture covers each round trip alongside the existing parent, frame, role,
label, and title values.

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
