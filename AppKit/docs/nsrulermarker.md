# NSRulerMarker model slice

`NSRulerMarker` stores its weak ruler, image, image origin, represented object,
marker location, and movable/removable/dragging/pinned flags in Tahoe's measured
field order. The local implementation exposes marker state, copy and keyed
coding, image geometry, and ruler thickness. `trackMouse:adding:` returns false
until the ruler and window event path can complete marker drag and removal.

## Tahoe static evidence

Reference cache: `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`).
Disassembly input: `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).

`ipsw class-dump` reports `_image` at `+0x08`, `_imageOrigin` at `+0x10`,
`_representedObject` at `+0x20`, weak `_ruler` at `+0x28`, `_location` at
`+0x30`, and the four state bits at `+0x38`; the instance extent rounds to
`0x40`. It declares `NSCopying`/`NSCoding`, image geometry, ruler thickness,
and marker tracking selectors.

Rizin inspected `-[NSRulerMarker setMarkerLocation:]` at `0x7ff8079f2de1`,
which stores directly at `self+0x30`. `thicknessRequiredInRuler` at
`0x7ff80715afa5` reads the weak ruler's flipped state and selects image-origin
or image-size-derived thickness. `imageRectInRuler` at `0x7ff807160ccf` uses
the ruler's flipped state when positioning the image. The initializer at
`0x7ff80715a8bf` stores the weak ruler, marker location, image and origin, and
sets the movable flag. These are static code-shape references; local copy,
coding, geometry validation, and no-drag behavior remain repository choices.

The fixture checks measured geometry, default/mutated flags, represented-object
retention, and copy state. It is compile-only evidence and has not been run in a
guest.
