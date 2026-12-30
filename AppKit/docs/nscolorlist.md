# NSColorList

`NSColorList` stores ordered, unique string keys and calibrated RGB colors. The
implemented slice supports lookup, replacement, indexed insertion, removal,
property-list persistence, and secure coding. A successful file load or write
registers the list by name; a later successful registration with the same name
replaces the earlier registry entry. Failed loads do not register an object.

The local `.clr` payload is an XML property list containing a format version,
name, editability flag, and ordered color records. This is a Pears format; it
does not claim compatibility with Tahoe's device-specific or archived color
list files. Invalid property lists are rejected. Color components must be
finite numbers.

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

The local implementation uses the Tahoe instance layout and keeps its lookup
arrays in those declared fields. Device-specific lists, frozen-list semantics,
notifications, and Tahoe's native file formats remain TODOs.
