# NSStackView frame layout

NSStackView now lays out arranged child frames for horizontal and vertical
orientation. It honors finite edge insets, spacing, center/edge alignment,
and fill, equal-fill, proportional-fill, equal-spacing, and equal-centering
distribution. Hidden children remain in `arrangedSubviews`; with
`detachesHiddenViews` enabled they are omitted from layout and keep their last
frame. Hidden-state observation, stack resizing, and layout-property changes
recompute frames.

This is a frame-based compatibility layer. Gravity-area APIs keep views in one
of Tahoe's three ordered areas (`leading`/`top`, `center`, `trailing`/`bottom`)
and expose each area's ordered views. The frame pass keeps the groups in that
order; exact Tahoe gravity priorities and center-area positioning still need
Auto Layout. It also does not detach hidden children from the superview or
solve baseline guides.

## Tahoe static evidence

Reference cache `temp/dyld-local/dyld_shared_cache_x86_64h` has SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`; extracted
AppKit `temp/extracted/AppKit` has SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.
`ipsw class-dump` confirms the orientation, alignment, insets, distribution,
spacing, arranged-subview, and four gravity-area selectors. Rizin inspected Tahoe
`setSpacing:` at `0x7ff806eb1e4c`, `addArrangedSubview:` at
`0x7ff806ebab28`, and `updateConstraints` at `0x7ff806e64589`. The first two
forward into private helpers; `updateConstraints` checks its constraint state
and forwards to `NSView`. These observations establish the API and dispatch
shape, not equivalence with the repository's frame distribution policy.
`viewsInGravity:` at `0x7ff806eb2d03` reads one of three arrays from the
measured `_private` storage; `addView:inGravity:` at `0x7ff806eb2cab` and
`insertView:atIndex:inGravity:` at `0x7ff806eb2d60` forward to private
insertion helpers. `setViews:inGravity:` at `0x7ff806f842ba` performs a larger
replacement path. The repository stores view-to-gravity associations out of
line and tests ordered group replacement without changing NSStackView's ivars.
