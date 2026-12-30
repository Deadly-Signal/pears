<!-- SPDX-License-Identifier: MIT -->
# NSView hierarchy ownership

`NSView` keeps a single strong parent-to-child edge and a weak child-to-parent
edge. `addSubview:` rejects self and ancestor insertions before mutation,
detaches a child from its previous parent, appends it to the destination's
subview array, and invalidates the old and new drawing trees. Removal is
idempotent and uses the existing measured `_superview` and `_subviews` ivars;
no instance fields were added. Moving a root between windows updates the
computed `window` value for its entire subtree through the responder chain.
For a window change, the local implementation sends
`viewWillMoveToWindow:` and `viewDidMoveToWindow` to every view in the moved
subtree; same-window reparenting does not send window-transition callbacks.
The focused fixture checks a moved root and child, content-root replacement,
and root transfer between windows. Moving another window's content root into a
subview also clears the former window's content ownership before insertion.

The `nsview_display.m` fixture checks ordering, reparenting, cycle rejection,
idempotent removal, and invalidation of both parents. The `nsview_keyview.m`
fixture checks window-transition callbacks on a nested tree and root transfer.
The first-window fixture checks `NSWindow.setContentView:` lifecycle callbacks
for root installation, replacement, removal, and transfer between windows.
Those sources are cross-compiled but not guest-run; source assertions do not
establish runtime parity. Remaining lifecycle gaps include view-controller
appearance transitions and notification timing for window attachment.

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
The base Tahoe `viewWillMoveToWindow:` at `0x7ff806defa37` and
`viewDidMoveToWindow` at `0x7ff806de3b09` are empty implementations; client
subclasses supply the observable hooks. The implementation's recursive
subtree delivery is repository behavior covered by the cross-compiled fixture
source, not an inference that Tahoe's base methods recurse.

For root replacement, `NSWindow.setContentView:` at `0x7ff806e0be32` in the
same exact reference artifact removes the previous root's responder links,
stores `_contentView`, and invokes window-transition hooks around the content
change. The local implementation sends the hooks recursively to the old and
new trees, keeps the old root alive through detachment, and leaves the measured
`NSWindow` layout unchanged. Cache SHA-256 is
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`; extracted
AppKit SHA-256 is
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
