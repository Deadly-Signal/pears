# NSGridView layout slice

This implementation lays out each visible row and column in the grid view's
current bounds. A positive `height` or `width` fixes that content dimension;
zero selects automatic sizing from the largest current content-view frame in
the track. Row and column padding expands the track around that content size,
and spacing is inserted only between visible tracks. The resulting track set is
centered in the bounds and row zero is placed at the top. Resizing the grid or
changing a track policy recomputes child frames and advances the constraint
generation.

Automatic sizing currently uses child frame dimensions because this tree does
not expose `NSView` intrinsic content size. Merged cells, custom placement
constraints, and alignment modes remain outside this slice; they need separate
constraint and measurement work.

## Tahoe static evidence

Reference: `temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
The extracted comparison artifact was `temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.

`ipsw class-dump` against that cache reports the row's height/top/bottom
padding at `+0x38/+0x40/+0x48` and hidden flag at `+0x50`. Column width,
trailing/leading padding, and hidden flag are at `+0x28/+0x30/+0x38/+0x40`.
The grid's row/column arrays and spacing remain at `+0x230` through `+0x248`;
its cell table is an `NSMapTable *` at `+0x250`.

Rizin inspection of extracted `AppKit` showed `-[NSGridRow setHeight:]` storing
the double at `+0x38` before notifying the owner, and
`-[NSGridColumn setWidth:]` storing at `+0x28` before the same owner update.
`-[NSGridView declaredLayoutConstraints]` increments the generation at `+0x258`
and visits rows. These observations establish field layout and invalidation
behavior; they do not establish the runtime sizing policy implemented here.
