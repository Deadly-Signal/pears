<!-- SPDX-License-Identifier: MIT -->
# NSCollectionView data and selection model

The data source now follows Tahoe's required item provider and per-section
count methods. `numberOfSectionsInCollectionView:` is optional and defaults to
one when a data source omits it. Counts are snapshotted by section, negative
counts become zero, and accumulated flattened selection indexes saturate
instead of overflowing. `itemAtIndexPath:` validates both section and item
before consulting the data source or single-section `content` fallback.

Selection is bounded by the current count snapshot. `selectionIndexes` and
`selectionIndexPaths` convert through the same section-prefix mapping; invalid
paths are ignored. Single-selection mode keeps the lowest flattened index,
disabling selection clears all selections, and disallowing empty selection
chooses the first available item when necessary. A data reload clamps stale
indexes and restores the required first selection when items remain.

Tahoe evidence came from macOS 26.7 build 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and its
extracted AppKit artifact `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
Foundation's extracted reference input is `temp/extracted/Foundation` (SHA-256
`04175c612ab24acfc0e7c880a25b535a134cdd3d329bdb5759503d37e66de46a`). Its
`NSIndexPath` declaration confirms the `indexPathWithIndexes:length:` factory
used to construct selected collection paths; Rizin inspected that method at
`0x7ff80420f52e`.
`ipsw class-dump --proto '^NSCollectionViewDataSource$'` shows the item
provider and per-section count as required, with the section-count method
optional. It also reports `selectionIndexPaths` as `NSSet *`. `ipsw dyld
symaddr` resolves `-[NSCollectionView selectItemsAtIndexPaths:scrollPosition:]`
to `0x7ff807d9db96`, `itemAtIndexPath:` to `0x7ff807d9ed25`, and
`numberOfSections` to `0x7ff806f91ab7`. Rizin shows selection validating the
index-path parameter before forwarding, and `itemAtIndexPath:` resolves the
item then checks its `NSCollectionViewItem` class. The local slice models data
and selection only; collection layout, item reuse, drawing, and runtime
delegate behavior remain incomplete.

The fixture covers multiple sections, invalid negative sections, one-section
data sources, required item lookup, flat-index/index-path round trips,
single-selection normalization, deselection, stale selection after reload, and
required nonempty selection. It is source coverage pending the next full
framework cross-build; it has not been guest-run.
