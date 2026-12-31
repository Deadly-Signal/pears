# NSFont ownership

The Tahoe x86-64h cache dump (`ipsw class-dump
temp/dyld-local/dyld_shared_cache_x86_64h UIFoundation --class NSFont --re
-V`) places `NSFont` in UIFoundation. The class declaration has no instance
variables; `maximumAdvancement` returns `CGSize`. The extracted
`temp/extracted/UIFoundation` has `_OBJC_CLASS_$_NSFont` and
`_OBJC_METACLASS_$_NSFont` at `0x7ff8437fdd78` and `0x7ff8437fdcd8`,
respectively. AppKit therefore must not define `NSFont` or add storage to its
declaration.

`AppKit/include/AppKit/NSFont.h` declares the subset used by this repository.
`AppKit/src/NSFont.m` is intentionally non-implementing and is not compiled or
linked by `build-responder.sh`. AppKit's UIFoundation reexport supplies the
class symbol. The build's font lookup fixture imports the AppKit declaration,
and `verify-uifoundation-reexport.sh` checks the single reexport, the absence
of a locally defined `NSFont` class, and the fixture's unresolved class
reference and AppKit dependency.

This is static ABI/linkage evidence against the cached Tahoe artifact, not a
runtime test or proof of full font API compatibility.
