<!-- SPDX-License-Identifier: MIT -->
# NSView hierarchy ownership

`NSView` keeps a single strong parent-to-child edge and a weak child-to-parent
edge. `addSubview:` rejects self and ancestor insertions before mutation,
detaches a child from its previous parent, appends it to the destination's
subview array, and invalidates the old and new drawing trees. Removal is
idempotent and uses the existing measured `_superview` and `_subviews` ivars;
no instance fields were added. Moving a root between windows updates the
computed `window` value for its entire subtree through the responder chain.

The `nsview_display.m` fixture checks ordering, reparenting, cycle rejection,
idempotent removal, and invalidation of both parents. The first-window fixture
also moves a nested content tree between two windows and checks both window
ownership results. These fixtures are host/target evidence only; they do not
establish guest runtime parity.

Static evidence is Tahoe 26 build 25G229 x86-64h. The class declaration and
method addresses came from
`ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit --class NSView --re -V`
using cache SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
Rizin inspected `addSubview:` at `0x7ff806de907c` and
`removeFromSuperview` at `0x7ff806e0c8ae` in the exact extracted artifact
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
Those routines access `_subviews` at offset 136 and `_superview` at offset 48,
and perform window-sensitive work around reparenting. Static reference evidence
is separate from the repository implementation and its fixture coverage.
