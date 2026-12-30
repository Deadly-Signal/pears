# NSColorList

`NSColorList` stores ordered, unique string keys and calibrated RGB colors. The
implemented slice supports lookup, replacement, indexed insertion, removal,
property-list persistence, and secure coding. A successful file load or write
registers the list by name; a later successful registration with the same name
replaces the earlier registry entry. Failed loads do not register an object.

The writer emits a secure keyed archive of the `NSColorList`; loading accepts
that archive, the earlier Pears XML property-list payload, and Tahoe's legacy
Release Two ASCII rows for calibrated RGBA colors: a count header followed by
`0 red green blue alpha key` records. Invalid counts, duplicate or empty keys,
unsupported constructor tags, malformed rows, and non-finite components are
rejected. Device-specific lists, named-color catalogs, and non-RGBA legacy
constructors remain TODOs.

Loading a file does not add it to `availableColorLists`. `writeToURL:nil` and
`writeToFile:nil` save as `<name>.clr` under the current user's Library/Colors
directory and register the list. An existing directory URL gets the same
name-based filename. Explicit file URLs remain private to the caller. Removing
a registered list's file removes that object from the local registry.

## Tahoe ABI evidence

Inspected `/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit` in
`temp/dyld-local/dyld_shared_cache_x86_64h` with `ipsw class-dump`. The class
has the eight declared ivars at offsets `0x8` through `0x40`, with total size
`0x48`. The compared artifacts were cache SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3` and
extracted AppKit SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`.

Rizin disassembly of that extracted AppKit confirmed the lookup/mutation
selectors and addresses:

- `-[NSColorList colorWithKey:]` at `0x7ff80706ba82`
- `-[NSColorList setColor:forKey:]` at `0x7ff8076ef533`
- `-[NSColorList insertColor:key:atIndex:]` at `0x7ff8076ef5a4`
- `-[NSColorList removeColorWithKey:]` at `0x7ff8076ef6fe`

Rizin inspected `-[NSColorList initWithName:fromFile:]` at `0x7ff8076edc47`;
it is a dispatch stub, so it is not used as body-level behavior evidence.
`-[NSColorList _parseReleaseTwoList:]` at `0x7ff8076ee32f` scans each color row
with the format `%d %f %f %f %f%n` at `0x7ff8076ee415`. This supports the
constructor tag plus four component values; accepting only tag `0` follows the
documented calibrated RGBA form. Apple's archived [Color Programming
Topics](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/DrawColor/Concepts/AboutColorLists.html)
states that color lists load several formats and save through the archiver API.
Apple's [`init(name:fromFile:)`](https://developer.apple.com/documentation/appkit/nscolorlist/init%28name%3Afromfile%3A%29)
reference says a file-loaded list is not added to
`availableColorLists` until it is saved in the user's color-list directory.
The implementation preserves that registry distinction and supports the
documented nil-path user-directory save.

The local implementation uses the Tahoe instance layout and keeps its lookup
arrays in those declared fields. Device-specific lists, frozen-list semantics,
notifications, named-color catalogs, and non-RGBA legacy constructors remain
TODOs.
