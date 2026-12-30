<!-- SPDX-License-Identifier: MIT -->
# NSImage named resource lookup

`+[NSImage imageNamed:]` checks a thread-safe, positive-only name cache, then
asks the main bundle for an exact resource name and tries PNG, PDF, TIFF/TIF,
JPEG, GIF, and ICNS extensions. If that lookup misses, it checks the bundle
that owns the receiving image class, then searches `NSBundle.allBundles` and
`allFrameworks`, skipping bundles already searched by identity. A found path
is loaded through the existing bounded file-backed decoder and the requested
name is retained. Concurrent loads converge on the cached instance; missing
names are not cached. Nil, empty, and missing names return nil.

Static evidence uses Tahoe 26 build 25G229 x86-64h. `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) lists
`+[NSImage imageNamed:]` at `0x7ff806da0eaf`,
`-[NSBundle pathForResource:ofType:]` at `0x7ff804185314`, and
`+[NSBundle bundleForClass:]` at `0x7ff804184c15`. Rizin inspected the image
method in `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`); its
entry rejects nil and enters a main-bundle lookup path. Rizin also inspected
`bundleForClass:` in `temp/extracted/Foundation` (SHA-256
`04175c612ab24acfc0e7c880a25b535a134cdd3d329bdb5759503d37e66de46a`), which
resolves an owning bundle from the class image when possible. These are Tahoe
reference findings; the positive cache and main, class, then loaded-bundle
search order are local policy and are not claimed as exact runtime parity.
`ipsw class-dump` identifies `NSBundle.allBundles` at `0x7ff804236ea1` and
`allFrameworks` at `0x7ff80423699c` in the same Tahoe cache. Rizin on the exact
`temp/extracted/Foundation` artifact (SHA-256
`04175c612ab24acfc0e7c880a25b535a134cdd3d329bdb5759503d37e66de46a`) shows
`allBundles` forwarding to the shared bundle table and `allFrameworks`
building its result through the same table. This supports those public
enumeration entry points; local resource precedence remains repository policy.
The file lookup still does not decode asset catalogs, symbol-backed images,
or multi-resolution representations. The fixture source checks nil, empty,
and missing names, and conditionally checks that repeated `NSApplicationIcon`
lookup returns one valid named object when the AppKit framework asset is
available. The fixture was not compiled or run because the available
PureDarwin stage is not a complete SDK.
