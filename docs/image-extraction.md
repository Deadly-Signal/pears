# Image extraction

## ipsw integration

[blacktop/ipsw](https://github.com/blacktop/ipsw) is MIT licensed. Installed
version 3.1.764 (commit `f5b9a9a59cc54fcf7fbc28c86de1b8c760080133`) is the
preferred extraction and header-dump tool because it handles slide-info v2
rebasing, subcaches, and Objective-C symbol generation out of the box.

### Extraction (ipsw preferred)

```sh
ipsw dyld extract <cache-main> \
  /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
  --objc -o temp/ipsw-extracted
```

Or use the wrapper that falls back to `dsc_extract` when ipsw is absent:

```sh
./scripts/extract-image.sh <cache-main> <install-path> <output>
```

On Tahoe 25G229, `ipsw dyld extract --objc` took 4.1 s and produced a 39,308,800
byte standalone Mach-O with 179,876 `llvm-nm` lines (vs 168,922 for
`dsc_extract`) thanks to added Objective-C metadata symbols. Running the Rust
unified inventory on either extracted image produced byte-identical JSONL
(51,575 lines). Keep `tools/dsc-extract/` as the dependency-free fallback and
for its host test.

### Header dumps and inspection

`ipsw` is also the fastest way to get human-readable headers, structural diffs,
disassembly, and Swift dumps:

```sh
# One class with implementation addresses
ipsw --no-color -V class-dump <cache-main> \
  /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
  --class '^NSApplication$' --re
# Every Objective-C header for an image
./scripts/dump-objc-headers.sh <cache-main> <install-path> <output-dir>
ipsw class-dump <new-cache> <dylib> --diff <old-cache>
ipsw swift-dump <cache-main> <dylib> --demangle
ipsw dyld info --dylibs --json <cache-main>
```

On Tahoe AppKit, a full `class-dump --re` took 1.59 s and 671,588 KiB peak RSS
to emit 193,736 lines covering all 2,573 classes; Rust's full structured scan
took 2.23 s and 102,316 KiB. The optional
`tests/test_objc_ipsw_reference.py` (set `OBJC_TEST_CACHE`, `OBJC_TEST_IMAGE`;
`IPSW` overrides the executable) checks:

- all 2,573 AppKit class addresses match between ipsw and Rust;
- ipsw's method implementation addresses for every class are a subset of
  Rust's (Rust has 71,878 method entries vs 66,820 address-annotated methods in
  ipsw class blocks because ipsw omits some category-contributed lists);
- named ivar offsets agree wherever both emit them;
- `ipsw dyld extract --objc` output yields byte-identical unified JSONL to the
  `dsc_extract` fixture.

### Objective-C metadata: keep Rust as the structured inventory

ipsw is not a replacement for `tools/objc-list-rs` for the Objective-C
metadata goal: its class-dump emits formatted text, has no schema 9 JSONL,
omits category-contributed method lists (71,878 Rust vs 66,820 ipsw methods),
and the installed version rejects our extracted AppKit as needing
cache-shared selectors. Its cache-direct AudioDSPGraph dump prints a blank
category target where Rust preserves the null pointer and separately provides
the `RPBHost` symbol hint. ipsw covers 13,137 ivars vs Rust's 13,541 named
ivars. These checks do not establish which tool is generally more complete;
use ipsw for extraction, quick headers, comparison and diffs, and Rust for the
structured inventory.

`osfile/os.dmg` is a raw APFS volume (not a DMG wrapper), sealed, case-insensitive:
`CheerSecurityFizz25G229.x86_64SystemCryptex`, macOS 26.7 (build 25G229).

## Mounting the APFS volume

- `7z` reads the APFS tree but cannot decode `com.apple.decmpfs` compressed
  files (0-byte outputs) — not sufficient.
- `apfs-fuse` (built in `temp/apfs-fuse/build/`) mounts the volume read-only and
  transparently decompresses files via FUSE 3. Works.

```sh
./temp/apfs-fuse/build/apfs-fuse osfile/os.dmg temp/mnt
# content is under temp/mnt/root
fusermount3 -u temp/mnt
```

Notes:
- If the daemonized mount disconnects, unmount it and run
  `./temp/apfs-fuse/build/apfs-fuse -d 1 osfile/os.dmg temp/mnt` as a
  supervised background process. In this environment that foreground process
  stayed available through sequential generic and symbolic integration tests;
  the cause of the earlier disconnections was not established.
- Opening files through the apfs-fuse mount is slow (~5 s per `openat` for the
  large cache files), so avoid per-entry/per-byte reads over the mount. Copy the
  needed cache files locally, or extract in one process that reads tables in
  bulk (dsc_extract does the latter).
- The image contains the SystemCryptex volume (`System/`, `usr/`); there is no
  standalone `AppKit.framework/AppKit` file on disk.

## dyld shared cache

The x86_64h shared cache lives in `System/Library/dyld/`:

| File | Size |
|------|------|
| `dyld_shared_cache_x86_64h` | 888,602,624 B (main; 3625 images) |
| `dyld_shared_cache_x86_64h.01` .. `.06` | subcaches |

- Main cache mappings: `0x7ff800000000` text, `0x7ff840000000` data, `0x7ff843520000`
  dirty data, `0x7ff880000000` linkedit. Subcaches are based at `0x7ff900000000`
  through `0x7ffe00000000`.
- The cache uses slide-info **v2** rebase chains (page size `0x1000`,
  `delta_mask=0x00ffff0000000000`, `value_add=0x7ff800000000`). Interior
  pointers in data are encoded as a target offset plus a delta to the next
  pointer in the page.
- `AppKit.framework/Versions/C/AppKit` is image index 41:
  `loadAddress 0x7ff806d8d000`, `__TEXT` size `0x17fcb17`, 112 load commands,
  60 sections across `__TEXT`, `__DATA_CONST`, `__DATA`, `__DATA_DIRTY`,
  `__LINKEDIT`.
- Its load commands have no `LC_DYLD_CHAINED_FIXUPS`; binds are already
  resolved into data pointers and rebased via slide info. Linkedit references
  (`LC_SYMTAB`, `LC_DYSYMTAB` indirect symbols, `LC_DYLD_EXPORTS_TRIE`,
  `LC_FUNCTION_STARTS`, `LC_DATA_IN_CODE`) are absolute offsets into the shared
  cache file.

## Building the lightweight extractor

`tools/dsc-extract/` is a self-contained C++23 extractor (MIT) that reads the
cache files directly (no FUSE library dependency). Build:

```sh
./tools/dsc-extract/build.sh
```

Usage:

```sh
# list images (optionally filtered)
./tools/dsc-extract/build/dsc_extract list \
  temp/mnt/root/System/Library/dyld/dyld_shared_cache_x86_64h AppKit

# extract one image to a standalone Mach-O
./tools/dsc-extract/build/dsc_extract extract \
  temp/mnt/root/System/Library/dyld/dyld_shared_cache_x86_64h \
  /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
  temp/extracted/AppKit
```

Set `DSC_EXTRACT_DEBUG=1` or `2` for the debug stack.

### What the extractor does

1. Opens the main cache header and every subcache listed in the header's
   `dyld_subcache_entry` array.
2. Looks up the image in the `dyld_cache_image_text_info` table and reads its
   Mach-O header/load commands from the cache VM mappings.
3. Copies non-`__LINKEDIT` segments to page-aligned output offsets while
   preserving their original `vmaddr`s (so pointers inside data stay meaningful).
4. Resolves slide-info v2 rebase chains with slide 0, turning encoded data
   pointers into plain absolute vmaddrs (AppKit: 232,613 pointers across
   `__DATA_CONST`/`__DATA`/`__DATA_DIRTY`).
5. Rebuilds `__LINKEDIT` as a compact blob containing only the referenced
   slices and rewrites all load-command offsets: `LC_SYMTAB` (nlist copied,
   string table filtered from 110 MB to ~6.9 MB for AppKit's 148,608 symbols),
   `LC_DYSYMTAB` tables, linkedit data commands (`LC_DYLD_EXPORTS_TRIE`,
   `LC_FUNCTION_STARTS`, `LC_DATA_IN_CODE`, ...), and zeroes empty tables so no
   stale cache offsets remain. Note: segments keep their original vmaddrs, but
   cross-image pointers still refer to cache addresses outside the extracted
   file; that is expected for static analysis.
6. Writes the standalone Mach-O (`file` reports
   `Mach-O 64-bit x86_64 dynamically linked shared library`) and prints a
   summary.

### Verified results

- `temp/extracted/AppKit`: 38,188,472 bytes, `__TEXT` at vm `0x7ff806d8d000`,
  60 sections, 148,608 symbols (`llvm-nm` reports 168,922 lines, i.e. named
  symbols plus STAB/debug entries), borer loads it as Mach-O x86-64 and
  disassembly resolves symbols such as `+[NSApplication sharedApplication]`.
- Subcache extraction verified with `/usr/lib/swift/libswiftAppKit.dylib`
  (from `.02`): 16,480 bytes, 2 symbols.

## Objective-C metadata

Approach: start with the rebased Mach-O's class metadata, then resolve pointers
outside the image against the original cache and its subcaches. Do not infer
runtime-loaded categories solely from static cache data.

The extracted AppKit has 2,573 class-list entries, 244 protocol-list entries
and 68 category-list entries. Some class metadata points into shared cache
optimization data, which is not copied into the standalone image. For example,
borer confirms `NSApplication`'s base-method pointer is `0x7ff826b8b499`.
The low bit tags a relative **list of lists**, not a method list; masking it
gives `0x7ff826b8b498`. Its header has entry size 8 and count 16. Each entry
contains a 16-bit image index and a signed 48-bit offset relative to the entry.
The last target is `0x7ff808085428`; other targets can be in subcaches.
At that last target the method-list header is `0xc000000f`, with 781 entries.
Image indices here belong to the Objective-C header-info table, not necessarily
the extractor's image-text table.

Inspect such pointers with:

```sh
python3 tools/objc-list/inspect.py <cache-file-containing-list> <tagged-pointer>
```

That inspector reports addresses and image indices only; it supports lists
wholly contained in one mapping of the supplied cache file. Use the cache-aware
tools below to resolve their method lists and image indices.

For the rebased standalone image, `python3 tools/objc-list/inventory.py
<extracted-image> [--class <name>]` inventories classes, metaclasses and
ivars as JSON. On this AppKit image it reads 2,573 classes and 13,541 ivars;
113 class method pointers are tagged list-of-lists pointers. `NSApplication`
has superclass `NSResponder` and 43 ivars, starting with `_keyWindow` at offset
32. Superclass names are resolved only when the superclass occurs in the same
class list; null names for other superclasses mean unresolved, not absent.
Class, metaclass and ivar metadata must be file-backed in the extracted image.
Protocols, properties and categories are not yet included in this class
inventory; pointers are retained for separate cache-aware analysis.

### Method lists

The cache-aware decoder follows direct and tagged lists, including targets in
subcaches, and emits selector, type encoding, and unslid implementation
address. It parses method encodings into return and argument type trees, frame
sizes and offsets; original strings and parser diagnostics are preserved.
Unsupported, malformed or missing strings do not increment the inventory's
cache-read error count. It supports relative entries (direct shared selector offsets or
indirect selector references), optional shared type offsets, and pointer
entries; pointer fields use v2 slide-chain fixups when applicable. Subcache
UUIDs are checked against the main cache. The reader currently requires the
modern subcache and Objective-C optimization headers and rejects other slide
versions instead of guessing.

An encoding beginning with decimal frame-size digits, such as `16@0:8`,
has no return-type bytes. The parser preserves the frame size and argument
offsets but marks the missing return type `unknown`; it does not infer a
source type. The real AppKit `NSColor` method `vectorRGBA` has this encoding.
Independently, Clang targeting x86-64 Apple emitted `16@0:8` for a synthetic
method returning an extended vector. Clang can also omit array element types:
`@encode` of a struct containing four extended vectors yielded
`{Missing=[4]}` with an incomplete-encoding warning. `[4]` therefore remains
an array of unknown element type, not proof that the element is a vector.

```sh
python3 tools/objc-list/methods.py <cache-main> --image <extracted-image> --class NSApplication
# Add --class-methods for the metaclass, or use --pointer <rebased-pointer>.
```

For build 25G229, `NSApplication`'s tagged instance pointer resolves to 16
lists with 915 method records, including category contributions from other
images; this is not a claim that all contributing images are loaded at runtime.
The class's own final list has 781 records. The metaclass has 7 lists with 39
records; `sharedApplication` resolves to `0x7ff806d92b20`. Borer identifies
that address as `+[NSApplication sharedApplication]`, and identifies the
decoded `0x7ff80763b4dd` as `-[NSApplication dealloc]`. Direct (untagged)
`_NSSolarium` decoding also resolves its `init` method.

### Objective-C image indices

The modern Objective-C optimization header points to a header-info-ro table.
Its entries contain signed offsets relative to their own fields: the first
points to the image's Mach-O header and the second to its Objective-C image
info. Join header addresses to the dyld image-text table's load addresses;
do **not** use a header-info index as an image-text index. The mapper preserves
multiple paths for aliases and reports an empty path list for unmatched entries.

```sh
python3 tools/objc-list/images.py <cache-main> [--index <number>]
python3 tools/objc-list/methods.py <cache-main> --pointer <pointer> --resolve-images
```

For build 25G229 the 24-byte-stride header-info-ro table contains 3,144 entries;
all join to image paths, spanning the main cache and all six subcaches. Index
21 resolves to AppKit at `0x7ff806d8d000`, index 51 to ViewBridge, and index
359 to InternetAccounts at `0x7ff9072ac000`. All 16 lists attached to the
`NSApplication` instance-method pointer resolve to paths; their final list
belongs to AppKit. These are static associations, not proof of runtime loading.
This mapper targets modern 64-bit cache headers and reads their image-text
table; other cache layouts remain unverified.

### Protocols and properties

```sh
python3 tools/objc-list/metadata.py <cache-main> --image <extracted-image> --class NSApplication
python3 tools/objc-list/metadata.py <cache-main> --image <extracted-image> --protocol NSTableViewDataSource
```

The decoder follows tagged or direct protocol and property lists into any
opened subcache, retaining image indices and raw property attribute strings.
Property records also decode flags, custom accessors, ivar and type tree,
retaining unknown and duplicate attributes and malformed-input diagnostics.
Protocol records include adopted-protocol references, required and optional
instance/class method lists, instance/class properties, flags, demangled name
and extended method type strings when present. Optional fields are gated by
the on-disk protocol size. Adopted protocols form a graph, visited once per
address so cycles do not recurse indefinitely. References are static cache
records, not necessarily runtime-canonical protocols or loaded images.

On build 25G229, `NSApplication`'s tagged pointers resolve to two protocol
lists with 1 and 10 references, and six property lists with 200 records. The first
protocol and property lists belong to image index 812 and are in subcache
address space; the class's own property list has 189 records. The transitive
protocol graph has 13 distinct records, including `NSObject`.
`NSTableViewDataSource` adopts `NSObject` and has 12 optional instance methods,
including `numberOfRowsInTableView:`. The input protocol section has repeated
references: do not equate its 244 entries with 244 distinct protocols.

### Categories

```sh
python3 tools/objc-list/categories.py <cache-main> --image <extracted-image> [--class <name>]
```

The decoder reads category section pointers from the extracted image and
category, class, method, protocol and property records from the cache and
subcaches. It records both regular and non-lazy section membership without
double-counting a record that appears in both. The image-info `0x40` flag
determines whether category records contain a class-properties field; absent
fields are reported as null, not an empty list. `__objc_catlist2` targets are
Swift stubs. The decoder checks the stub marker and resolves names only from
defined Objective-C class symbols at the exact stub address in the extracted
image. A null target class is preserved as null.

Swift's documented stub layout contains a small `isa` marker and an
initializer pointer, not a class name. Class symbols provide the raw Objective-C
runtime name, which may be Swift-mangled; no demangling or runtime
initialization is implied. Imports and debug symbols are ignored, and missing,
conflicting, or invalid-marker cases are explicitly unresolved. Pass
`--symbol-image <extracted-image>` (repeatable) to the category or unified
tool to supply symbols from other extracted cache images. Use images extracted
from the same cache: the tool checks addresses, not the supplied image UUIDs.
It does not discover absent symbols or infer names from nearby bytes.

As a separate, symbol-independent fallback, `swift_type` may contain a
qualified **source-level** name recovered from a Swift class context descriptor.
It does not replace `name`, since a source name does not establish the
Objective-C runtime name. The current x86-64 reader recognizes a specific
initializer tail-jump and two accessor instruction sequences, verifies the
descriptor's accessor points back to that accessor, and requires a
non-generic class. Its parent chain may contain named class, struct, or enum
contexts followed by a module; indirect parents and cycles are handled.
`contexts` records each nominal name, kind, address, and generic flag;
`generic_context` indicates whether any context is generic. These are nominal
names, not specialized type names, generic arguments, or runtime names. The
stub's own generic descriptor, anonymous and extension contexts, other thunk
patterns, and unsupported data remain unresolved. The decoder never executes
code; a missing `swift_type` does not prove no descriptor exists.

ExtensionKit in the same build provides a real `__objc_catlist2` example:
the stub at `0x7ffb43b37a60` has marker `1` and initializer
`0x7ffb1315d2c0`. Its exact-address defined symbol
`_OBJC_CLASS_$__TtC12ExtensionKit32_EXRunningUIViewServiceExtension`
provides the raw name `_TtC12ExtensionKit32_EXRunningUIViewServiceExtension`.
Borer confirmed both stub words in the extracted image. The unified inventory
reports 33 classes, 5 categories, 40 reachable protocols, zero errors and zero
unresolved stub names for this image.
With symbols deliberately disabled, borer identifies initializer
`0x7ffb1315d2c0` jumping to accessor `0x7ffb1315c170`, which references class
descriptor `0x7ffb1317c488`. Its descriptor and module names yield
`ExtensionKit._EXRunningUIViewServiceExtension`; this agrees with the
independent symbol but does not establish a general mangling rule. A second
accessor pattern recovered `GroupActivities.SystemCoordinatorHostConnection`
and `GroupActivities.SystemCoordinatorClientConnection` from stubs at
`0x7ffb42fd5038` and `0x7ffb42fd5a48` with symbols disabled. More thunk forms
remain to be investigated.

The same fallback additionally recognizes a call/return initializer and two
specific metadata-accessor bodies. It verifies the descriptor's accessor
backpointer and never executes code. Build 25G229 `__objc_stublist` examples
include `MacinTalk.MTMacinTalkAUSPAudioUnit` (initializer `0x7ffd034193a0`,
descriptor `0x7ffd03433a2c`) and
`ImagePlaygroundInternal.MagicViewController` (initializer `0x7ffe1735a990`,
descriptor `0x7ffe1773c630`). These are stub-list entries, not category stubs.

An exploratory scan of this cache found 313 entries in 87 `__objc_stublist`
sections. Of 308 tail-jump initializers, 282 yielded nominal chains; the
remaining 26 had non-nominal contexts under the original nominal-only reader.
All five call/return initializers
matched the new forms, of which four yielded nominal chains and one had an
anonymous parent. Together with the 29 category-stub entries, 315 of 342
entries yielded nominal names. No generic contexts were observed in that
sample. This does not establish coverage for other caches or architectures.

An exploratory scan of the image paths in the same 25G229 x86-64h cache
found 29 non-null `__objc_catlist2` entries with stub markers, all recognized
by the existing two accessor patterns, with no reported header parse errors.
This sample does not establish coverage for other caches, architectures,
stub lists, or runtime-generated classes. Descriptor flag bits 8–15 must be
zero in this reader; historically Swift described these as a descriptor version,
while current Swift headers reserve them. Unrecognized layouts stay unresolved.

The NewsUI2 image demonstrates why source and Objective-C runtime names must
remain separate: its `NewsUI2.SceneDelegate` descriptor corresponds to the
exact-address Objective-C symbol `_OBJC_CLASS_$_TSSceneDelegate`. Its
`NewsUI2.RecipeFilterViewController` stub has no matching class symbol in the
extracted image but its descriptor name is available. Borer confirms that the
SceneDelegate accessor at `0x7ffb0342d3b0` references descriptor
`0x7ffb03e8d130`. Neither descriptor proves the runtime name when the class
symbol is absent.

Independent context-chain tests use real GroupActivities descriptors, not
category stubs: `0x7ffb13969be8` names the generic class
`GroupActivities.GroupSession`, and `0x7ffb13969c44` names its generic-context
nested enum `GroupActivities.GroupSession.State`. The extracted image's
descriptor symbols independently identify `GroupSessionCMn` and
`GroupSessionC5StateOMn`. Borer confirms class descriptor flags `0x800000d0`,
including the generic bit. No concrete generic instantiation is inferred.
Synthetic tests separately validate nested generic parents through the stub
accessor path; no real nested category-stub example has yet been identified.

The separate `swift_context.context_chain()` API also inspects anonymous and
extension descriptors. It preserves extended symbolic name bytes, optional
anonymous mangled names, generic header counts and parent chains, without
assigning runtime or qualified names to unnamed contexts. It does not change the
nominal-only category-stub fallback. In build 25G229 GroupActivities, extension
`0x7ffb1396a8cc` has one generic parameter and two requirements; anonymous
context `0x7ffb13969e6c` has a nominal parent. Both pass extracted-image
fixtures; a cache-backed fixture exists but its latest run was blocked when
the FUSE process was killed. Generic anonymous descriptors remain synthetic-only.

The MailUI standalone stub at `0x7ffa4340d418` uses initializer
`0x7ffa0c43d1f0` and class descriptor `0x7ffa0c4fb3d8`. Its chain includes
module `MailUI`, named anonymous context `0x7ffa0c4fb3cc`, and class
`HighlightedMessageViewController`. Its mangled name is preserved, not
substituted for an Objective-C runtime name. Cache-backed unified inventory
and synthetic tests validate this case. NewsUI2's 14 standalone stubs include
13 nominal chains and one anonymous-parent chain (`FollowingTouchInsetsButton`).

Survey all cache image headers and static stub-list slots with:

```sh
python3 tools/objc-list/stub_survey.py <cache-main> > <survey.json>
```

The survey follows cache pointer fixups, checks each marker, and reports
non-nominal or unrecognized entries and image/slot errors explicitly. On build
25G229 it examined 3,625 image headers and found 313 entries in 87 images:
286 nominal and 27 non-nominal chains, with zero reported read errors and no
unrecognized initializer among those entries. The 27 chains contain three
extension contexts, one named anonymous context and 24 unnamed anonymous
contexts (one chain has two anonymous contexts). SwiftUI's
`0x7ff94415df08` has an extension parent whose symbolic name bytes are
`024de53a28`; SensitiveContentAnalysisUI's `0x7ffe44edab18` has two anonymous
parents, and WorkflowEditor's `0x7ffe45121a50` has an anonymous, struct and
class parent chain. These three shapes have cache-backed regression tests.
The names describe static descriptor components, not Objective-C runtime names
or concrete generic instances. Other cache builds, architectures, stub
sections outside `__DATA*`, and unsupported context/thunk formats remain
unvalidated. The survey took 38.56 s and 35,024 KiB on the FUSE mount.

### Swift nominal generic signatures

```sh
python3 tools/objc-list/swift_generic.py <cache-main> <descriptor-vm-address>
```

Approach: for a generic class, struct or enum, read its fixed descriptor, the
trailing type-generic header, parameter descriptor bytes and aligned 12-byte
requirement records. This reports counts, key-argument flags, parameter kinds,
requirement kinds, subject addresses, raw target words and kind-specific target
information. Tagged protocol and conformance references retain direct/indirect
status; indirect slots use cache pointer fixups. Swift protocol targets receive
a limited fixed-header check; Objective-C protocol layouts and conformance
targets are not validated. An address alone is not a validated descriptor.
Unmapped and null indirect slots are marked in the target record rather than
counted as decode errors. The
unified inventory also attaches `generic_signature` to each generic context in
a verified category-stub descriptor chain, after class filtering. Decode errors
are inline on that context and included in the summary error count. This does
not infer a runtime name; no real nested category stub has yet been validated.
Unknown kinds and reserved parameter bits remain visible. Subject and
same-type/base-class/same-shape target names are scanned as binary symbolic
names, with a 4,096-byte bound. Payload bytes can include zeroes; marker 1 and
2 context references receive a limited context-header check, not full
descriptor validation or demangling. Unrecognized markers and truncated or
unmapped scans retain explicit statuses. When the generic header's type-pack
flag is present, the reader decodes the trailing pack-shape header and records,
preserving unknown kinds and reporting count, order and shape-class invariant
violations. These describe argument layout, not concrete arguments.
When the header's optional flags request further sections, the reader advances
in ABI order: a conditional inverted-protocol bitset and cumulative requirement
counts with an aligned requirement array, then an aligned value-type count and
records. Unknown kinds, counts and ordering violations remain visible; value
records describe parameter types, not runtime values. Concrete generic
arguments and runtime state remain undecoded.

The trailing layouts follow Swift's published ABI and have synthetic valid,
unknown and malformed-record coverage. Build 25G229 `Foundation` provides a
real positive pack fixture: the symbol
`_$s10Foundation20PredicateExpressionsO18ExpressionEvaluateVMn` is at
descriptor `0x7ff8050f6d70` (reached from `__swift5_types` entry
`0x7ff80510312c`). Its header `0x7ff8050f6d8c` has flags `0x1`, three
parameters, three requirements and six key arguments. Its pack header
`0x7ff8050f6dc4` reports two packs and one shape class, with metadata index 2
and witness-table index 5, both using shape class 0. A scan of the extracted
GroupActivities, ExtensionKit, NewsUI2 and NewsFeed nominal type lists found no
flagged pack headers among direct generic descriptor references; this is not a
cache-wide coverage claim.

In build 25G229, `GroupActivities.GroupSession` at `0x7ffb13969be8` has one
type parameter, one protocol requirement and two key arguments; borer verifies
its generic header at `0x7ffb13969c14` and requirement at `0x7ffb13969c28`.
Its indirect protocol slot `0x7ffb41ee2c38` resolves to `0x7ffb1396a6fc`,
independently identified by the image symbol as the Swift `GroupActivity`
protocol descriptor.
In the extracted GroupActivities image a same-type target at
`0x7ffb1395ff9a` contains a complete indirect reference followed by a
terminator. The adjacent name at `0x7ffb1395ffa0` has payload `e7a60000` and
points to struct descriptor `0x7ffb1396a688`, independently identified by its
symbol as `GroupSessionObserver`. The payload's zeroes are not terminators.
Its nested enum `State` and struct `Timestamps` independently have the same
counts. These counts describe metadata layout, not concrete type arguments.
The layout follows Swift's open-source
[`GenericContext.h`](https://github.com/swiftlang/swift/blob/main/include/swift/ABI/GenericContext.h)
and [`MetadataValues.h`](https://github.com/swiftlang/swift/blob/main/include/swift/ABI/MetadataValues.h);
the sources are not included here.

Build 25G229 AppKit has 68 distinct category records, with one also in the
non-lazy list. The image reports dyld category optimization, so these cached
records can represent optimized category contributions rather than the
original source-level category boundaries. The records contain 373 instance
and 110 class method entries, 18 protocol references, and 66 instance property
entries. `NSPointerArray`'s `AppKit` category includes
`movePointerAtIndex:toIndex:` at `0x7ff807192d10`. The target classes
`NSDiffableDataSourceSnapshot`, `TIInputContextHistory`, and
`NSCollectionLayoutItem` reside at subcache addresses. Static category metadata
does not establish which categories are active in a running process.

### Unified inventory

```sh
python3 tools/objc-list/unified.py <cache-main> --image <extracted-image> > <output.jsonl>
# Add --class <name> for a scoped inventory and its reachable protocols.
```

The inventory reads `__objc_classlist`, `__objc_nlclslist` and
`__objc_protolist` in `__DATA*` segments of rebased x86-64 images. Class
records group slots by target address in `class_list_slots`, retaining each
section and slot address. Non-lazy membership alone does not establish that
`+load` ran. Tahoe AppKit's four non-lazy slots target `NSApplication`,
`NSBinder`, `NSNextStepFrame` and `NSColor`, all among its 2,573 classes.
Foundation has seven non-lazy slots. Protocol roots retain duplicates until
graph traversal.

Class records preserve strong and weak ivar-layout pointers as bounded raw
hex strings and skip/scan word runs. A zero pointer remains null, not an
inferred empty ownership layout. Nonzero bytes encode a high-nibble skip and
low-nibble scan; the terminating zero is retained. Invalid, unreadable, or
excessively long layouts carry explicit status. The first class-ro field is a
union: for `RO_META` it is a non-metaclass pointer, not an ivar layout.
ARC runs are relative to the pointer-aligned instance start; GC layouts and
runtime class realization may differ, so these static runs do not assert
absolute ivar ownership. See Apple's open-source
[objc4 runtime headers](https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-runtime-new.h)
and [runtime layout handling](https://github.com/opensource-apple/objc4/blob/master/runtime/objc-runtime-new.mm).
In the extracted Tahoe AppKit image, 903 non-null class layouts decoded
successfully; `_NCPushRegistration` has strong `023100` and weak `4100`.

Schema 6 adds `class_list_slots` and image-wide `reference` records for
`__objc_selrefs`, `__objc_classrefs`, `__objc_superrefs` and `__objc_protorefs`.
Each rebased slot retains its target and cache-resolved name, including
duplicates. Null targets remain null; read failures carry errors. Super
references identify the pointed-to class or metaclass. Protocol references
do not imply adoption. Class-filtered scans omit image-wide references.
On Tahoe 25G229, all 41,601 selector, 2,037 super and 232 protocol slots in
AppKit resolved, as did 8,157, 609 and 39 respectively in Foundation
(41.02 s combined, 88,460 KiB). Neither image had a class-reference section;
IMFoundation's `0x7ff842295860` slot resolves to `NSException`. Set
`OBJC_TEST_IM_IMAGE` to its extracted image alongside `OBJC_TEST_CACHE`
to check the slot and repeat the section survey.

Schema 7 adds image-wide `number` records. Foundation's class ivars confirm
integer encoding and signed storage at offsets 8 and 16, and float/double
values at offset 8. Check the class via the cache before interpreting bytes.
Retain the encoding separately because signed storage can box unsigned types.
Raw hex preserves padding and NaN payloads; nonfinite values use strings.
AppKit decoded 483 integers, 65 doubles and two floats; Foundation decoded
198 integers. The 3,625-header survey found 52 class-reference sections and
1,115 integer, 429 double and 137 float sections. These are section counts,
not a validation of every literal.

Schema 9 adds image-wide `literal` records for `__objc_dataobj` and
`__objc_dateobj`. On 25G229 the class ivars confirm `NSConstantData` length
and bytes at offsets 8 and 16, and `NSConstantDate` double `_ti` at 8.
Keep the interval numeric without assuming a calendar conversion. Check
nonempty byte ranges against a single local `__objc_databytes` pool in
`__TEXT` or `__DATA*`. `bytes_hex` is extracted storage; `cache_bytes_hex`
preserves differing original storage. All 34 differences in CoreVideo were
24-byte payloads with one rebased pointer at offset 8.

Set `OBJC_TEST_LITERAL_DIR` to the extracted fixture directory alongside
`OBJC_TEST_CACHE` and run `python3 -m unittest tests.test_objc_data_literals`.
The four data sections contain CoreText (30), CoreVideo (102),
ProactiveSupport (one empty object) and libXTFontStaticRegistryData.dylib
(518). The last image also contains the only date (`793933867.0`).

The Rust port in `tools/objc-list-rs/` has a bounded 64-bit little-endian
Mach-O section reader and modern split-cache mappings with v2 slide fixups.
`objc-list sections <image>` emits section metadata and `objc-list pointer
<cache> <hex-address>` reads a fixed-up pointer. The Rust cache reader uses
positioned reads and loads slide metadata once; bounded per-reader FIFO caches
hold up to 4,096 file pages and 4,096 decoded slide pages. `objc-list string`
emits raw string bytes as hexadecimal (or `null` for address zero), preserving
invalid UTF-8; strings are limited to 65,536 bytes. Six 25G229 cache pointers matched Python, including
CoreVideo payload fixups. Set `OBJC_TEST_CACHE` for the real-cache Rust test.
Python remains the behavioral reference for the Rust inventory.
`objc-list inventory <image>` emits the earlier tab-separated core view.
`objc-list methods <cache> <hex-pointer>` decodes direct and tagged relative
list-of-lists, small relative entries and pointer entries. It emits selectors,
implementation addresses, raw type strings and structured `decoded_types`
including partial nodes, character spans and diagnostics. The Rust parser
follows the Python Apple ABI grammar and limits nesting to 128 levels.
Pass `--raw` to omit type trees and `--resolve-images` to attach cache image
records to tagged groups. `methods-many` loads the image table once per batch.
Unified inventory always annotates tagged lists.
Synthetic parity also covers slide-fixed pointer entries, direct type-buffer
offsets, signed list targets and shared empty lists. `methods-many` reuses one
cache reader for an ordered batch. For 90 requests (41,610 method records),
median end-to-end time across five local runs was 185 ms in release Rust and
407 ms in Python. Both emitted equivalent compact JSON with type parsing
disabled on the Python side; timings include process startup and serialization.
With complete structured types enabled, 15 requests (6,935 method records)
matched Python and took 136 ms in release Rust versus 324 ms in Python
(five-run medians, including startup and compact JSON serialization).
`objc-list inventory-json <image>` emits static JSON with class and metaclass
records, superclass names within the image, ivars, list slots, and strong/weak
ivar layout runs. `tests/test_objc_rust_inventory.py` compares the complete
JSON object against Python on synthetic, AppKit and Foundation fixtures.
Focused Rust layout tests cover null pointers, termination, scan runs,
out-of-bounds scans and unreadable addresses. This parity is only for the
standalone extracted-image inventory. The separate `properties`, `protocol-refs`,
`protocol-graph` and `categories` commands decode cache metadata using shared
tagged-list, pointer-fixup and type parsers. Category class names can use defined
Mach-O symbols, including repeatable `--symbol-image` inputs, and verified
x86-64 Swift stub thunks can resolve nominal Swift types.
`tests/test_objc_rust_metadata.py` compares complete JSON for synthetic
cross-subcache and cyclic records, AppKit metadata, and GroupActivities Swift
categories. For the 68 AppKit categories, full JSON took 49 ms in Rust vs.
128 ms in Python (seven-run medians with startup and serialization).
Rust `numbers`, `collections`, `data-literals` and `references` emit ordered
JSON arrays using rebased image storage for records and the cache for name
resolution. They preserve raw storage, duplicate/weak slots, and per-record
errors. Data literals additionally retain original cache bytes when different
from the extracted payload. `tests/test_objc_rust_literals.py` compares full
records on synthetic, AppKit and Tahoe literal fixtures. AppKit reference
output (43,870 records) took 172 ms in Rust vs. 430 ms in Python (five-run
medians including startup and serialization).
Rust Swift commands decode context chains, symbolic names, generic signatures,
and standalone stub lists. The stub resolver follows only the verified x86-64
thunk shapes and shares the context parser with category decoding. `header-images`
joins Objective-C header-info indices to cache paths by Mach-O address.
`tests/test_objc_rust_swift.py` compares complete synthetic and Tahoe records,
including Foundation pack shapes and the full stub survey. The 25G229 survey
matched all 3,625 images and 313 stub entries (27 non-nominal); median end-to-end
time across five runs was 65 ms in release Rust versus 288 ms in Python.
Rust `objc-list <cache> --image <image>` streams schema 9 JSONL, with
`--class` and repeatable `--symbol-image` options. The `unified` subcommand
accepts the same arguments. `tests/test_objc_rust_unified.py` checks complete
ordered records, filtering, diagnostics and exit status on synthetic, AppKit
and GroupActivities fixtures. An `--image` option selects unified output even
when the cache is named after an inspection command, such as `sections`.
`objc-list unified --image <image>` uses a cache named `unified`; supplying
another positional cache argument selects the explicit `unified` subcommand.
AppKit emitted 51,575 rows; five-run medians
were 2.21 s and 109,432 KiB peak RSS in Rust versus 5.23 s and 113,604 KiB in
Python. Rust preserves invalid UTF-8 in metadata as JSON `\udcXX` escapes,
matching Python's `surrogateescape` behavior without lossy replacements.
Differential cases cover cache paths, class and symbol names, selectors,
type-encoding spans, non-UTF-8 class filters, and CLI diagnostics.

### Tahoe section coverage

Enumerating load commands across all 3,625 image headers on 25G229 found five
runtime-specific sections, all in `libobjc.A.dylib`: `__objc_opt_ro`
(16,384 bytes), `__objc_opt_ptrs` (8), `__objc_scoffs` (48),
`__objc_msg_break` (16), and `__objc_init_offs` (empty). General Mach-O
`__init_offsets` appeared in 137 images. The class, protocol, and category
walkers already follow records into `__objc_data`, `__objc_const`,
`__objc_ivar`, `__objc_methlist`, and the name/type string pools; this does
not measure whether every byte in those pools is reachable.

Use Apple's open-source [dyld optimization header][objc-opt-header] and
[objc4 initializer rewrite][objc-markgc] as layout references. Verify the
on-cache version and lengths before decoding offsets. `objc-list
objc-optimization <cache> [selector|class|protocol]` streams the modern v1/v2
header and version-zero lookup tables as separate cache-wide JSONL. String
offsets are signed and table-relative; object addresses are cache-relative.
Duplicate targets preserve order, repeated addresses, and image indices
(join with `header-images`). The command enumerates occupied slots directly.
The bounded table reader rejects arrays outside their cache mapping.

On 25G229, the v2 header's six addresses agree with `libobjc`'s v16 header.
The tables emitted 1,318,686 selector, 186,366 class, and 27,449 protocol
entries. The integration test independently reads sampled table slots and
cross-checks `NSApplication` against the extracted AppKit class list and
`NSObject` against protocol metadata.

`objc-list initializers <rebased-image>` and `initializer-survey <cache>
[install-name]` emit linked `-init` routines in `LC_ROUTINES_64`
load-command order, then static function arrays in Mach-O section order and
slot order. The survey applies slide fixups to pointer-array slots; routine
targets are absolute unslid addresses. Routine records retain `init_module`.
Offset slots are unsigned 32-bit displacements from the Mach-O header; a
zero offset denotes that base, while a zero pointer is null. General sections
are recognized by Mach-O section type. libobjc's `__objc_init_offs`,
`__objc_init_func`, and `__objc_term_func` are recognized by name because
objc4 clears the section type. Empty sections are retained. A null
`LC_ROUTINES_64` target is rejected. This is a static inventory in file
order, not runtime execution order.

The Tahoe survey matched an independent Python decode of all 3,958 slots
in 137 standard `__init_offsets` sections and found no `LC_ROUTINES_64`
commands in cached images. libobjc's `__objc_init_offs` was present and
empty. Synthetic fixtures cover two ordered routines, renamed pointer
arrays, terminators, duplicate and null slots, and split-cache pointer
fixups.

`objc-runtime-sections <cache>` inventories libobjc's `__objc_scoffs`,
`__objc_msg_break` and `__objc_opt_ptrs` words in section order. It resolves
cache pointers in the optimization-pointer section and the address word of
each messenger breakpoint pair; other words remain raw. The objc4
[messenger source](https://github.com/opensource-apple/objc4/blob/master/runtime/Messengers.subproj/objc-msg-x86_64.s)
describes breakpoint pairs and their zero terminator. The decoded breakpoint
list retains numeric types and maps 1–4 to enter, fast exit, slow exit and
nil exit; unknown types remain numeric. It reports whether a terminator is
present and the number of trailing pairs, while retaining all raw words.
In 25G229 `__objc_scoffs`
begins with 4 followed by five zero words, the breakpoint section contains
two zero words, and `__objc_opt_ptrs` resolves to `0x7ff8437ad888`.
The first optimization pointer is `protocolClass` in dyld's
[shared-cache header][objc-opt-header]; its Tahoe target also matches the
`Protocol` class hash-table entry. Subsequent pointer words remain unlabelled.
`objc-scoffs <rebased-libobjc>` locates the version and offset array via
symbols, checks their section bounds and decodes the four version-4 pointer
slots: method-name start/end and inlined-selector start/end. It requires
rebased input with an nlist symbol table. The version is a 32-bit integer;
padding and placement are not assumed. Tahoe's array starts 16 bytes into
the section, and all four pointers are zero. Apple's
[objc4 declarations](https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-internal.h)
and [dyld builder](https://github.com/apple-oss-distributions/dyld/blob/main/cache_builder/NewSharedCacheBuilder.cpp)
confirm the roles and symbol-based discovery. This does not establish
complete metadata coverage.

`image-info <rebased-image>` and `image-info-survey <cache>` expose the
image-info version, individual low-byte flags and packed Swift ABI version
fields, without modifying unified schema 9. Bits are interpreted using
the current [objc4 ABI definitions](https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-abi.h);
older runtimes may assign historical meanings to individual flags. Raw
flags and the original version are always retained.
On 25G229 the survey matched independent section reads for 3,144 images:
all have version 0, with 1,479 Swift ABI byte 0 and 1,665 byte 7.
objc4 also defines `__objc_dupclass` records consulted in the main image;
the shared-cache survey alone cannot establish coverage of executable-only
metadata.
`duplicate-classes <rebased-image>` inventories the pointer-sized linker-set
slots in `__objc_dupclass`, then follows each non-null pointer to its 72-byte
record (version, flags, and 64-byte name). It preserves unterminated names,
unknown flags, and null slots. The command does not imply the image is a main
executable. The pointer indirection follows
[dyld's duplicate-class reader](https://github.com/apple-oss-distributions/dyld/blob/dyld-852.2/dyld3/ClosureBuilder.cpp).
Synthetic tests cover the layout; no real executable fixture has been checked.

The 25G229 shared-cache section audit found 33 distinct `__objc_*` names.
These comprise the decoded list and reference sections, literal pools,
metadata backing pools, Swift stub lists, image info, initializers and the
libobjc-specific sections above. Section-name enumeration alone cannot prove
that every nested record, executable-only section, or Swift descriptor is
decoded. In particular `__objc_dupclass` did not appear in the cache survey.

`legacy-metadata <rebased-image>` inventories legacy `__objc_msgrefs`
two-pointer records (messenger, selector), resolving selector names only
when readable inside the image, and records `__objc_rawisa` and
`__objc_fork_ok` section declarations including empty markers. Raw pointer
values require a rebased image; external selectors may be unresolved. See
[objc4 section readers](https://github.com/opensource-apple/objc4/blob/master/runtime/objc-file.mm)
and [Clang's message-reference layout](https://github.com/llvm/llvm-project/blob/main/clang/lib/CodeGen/CGObjCMac.cpp).
The runtime interprets the raw-ISA marker conditionally for the main
executable; merely finding a marker does not establish runtime behavior.
Neither message refs nor these markers appeared in the 25G229 cache survey;
the synthetic fixtures do not substitute for a real legacy image.

The local APFS image mounted successfully at a user-owned mount point.
Seven x86-64 executables inspected (six WebKit services and `jsc`) contained
neither `__objc_dupclass` nor `__objc_rawisa`; this does not validate
nonempty duplicate-class records.

### Coverage baseline and approach

See [`docs/objc-metadata-completeness.md`](objc-metadata-completeness.md) for
the cache-wide completeness definition, final Tahoe accounting and the
`objc-pool-audit` byte-level results.

Use `objc-coverage <cache>` before adding further formats: it counts each
class/category/protocol/stub/reference root slot, checks pointer fixups and
tests target readability, retaining per-slot errors. On Tahoe 25G229, 3,625
images contain 203,741 class-list slots, 58,760 protocol-list slots,
10,758 category-list slots, 313 stub slots, and 2,653,257 selector-reference
slots; no root-read errors were reported. A 5.49 s run used 78,880 KiB peak
RSS. An independent Python section walk checks all section and slot counts.
Readability is **not** a semantic decode or completeness claim: tagged stub
targets, nested metadata, duplicate roots, executable-only sections, Swift
contexts, and actual runtime behavior require separate checks.

`section_census` lists every `__objc_*` segment/section pair, total byte
size and an audit role; unknown pairs include image addresses and paths in
`unclassified`. The 25G229 cache has 40 such pairs across 33 distinct
names and no unclassified pairs. Role classification is **not** proof of
content decoding: metadata backing pools may contain unreachable records,
and section-name checks do not cover differently named sections.

`--semantic` additionally checks cache-side section sizes, record reads and
fixed-up `isa` class names for 169,272 constant-object records: 54,688
integers, 877 floats, 9,561 doubles, 40,807 arrays, 62,687 dictionaries,
651 data objects and one date. It also checks bounds and reads of 166,181
array/dictionary vectors (1,398,187 fixup slots) and 473,341 data bytes,
plus integer encoding strings. No errors were found. The report's historical
`valid_headers` field counts records passing all these checks. That audit is
not itself an independent comparison of decoded values or proof that vector targets
are valid objects. A full semantic survey took 58.39 s and 130,680 KiB peak
RSS. Python independently counts all section pairs, bytes and literal
record slots.

`cache-literals <cache>` streams JSONL for each cache-resident number,
array, dictionary, data and date literal without extracting images. The
records preserve addresses, fixed-up pointers, integer encoding and signed
storage, floating-point bits and values, vector entries, and data bytes.
Out-of-range vectors or payloads stop the command with the record address;
partial output must not be treated as complete unless the command succeeds.
On 25G229, `tests/test_objc_rust_cache_literals.py` independently compared
all 169,272 streamed records with Python's cache reader, including 1,398,187
vector slots and 473,341 data bytes; it also matched 886 AppKit records to
the existing extracted-image decoders. The two parity tests took 12.60 s
and 276,864 KiB peak RSS; the Rust stream alone to `/dev/null` took 1.58 s
and 78,676 KiB. This validates the represented fields, not object target
validity, unrepresented padding, runtime semantics, or all metadata families.

`literal-audit <cache>` indexes section ranges across images, checks every
collection pointer against its containing section and class header, and
reports ambiguous, unknown, null or malformed targets with source slots.
For `__objc_*obj` and `__cfstring`, it also checks record boundaries and
expected class names; `__const_cfobj2` targets are only checked for a
resolvable class, not a known record boundary. It unions referenced ranges
in each image's `__objc_arraydata` and `__objc_databytes`, preserving every
gap's address, size and nonzero-byte count. Aliased payloads count once.

On 25G229, 1,398,187 slots reference 548,023 distinct targets with no audit
findings. They include 1,049,677 `__NSCFConstantString` slots and 25,761
`__const_cfobj2` slots naming `__NSCFBoolean`, `__NSArray0` or
`__NSDictionary0`, plus the previously enumerated Objective-C literal
families. Of 11,623,968 array-data bytes, 11,185,496 are referenced and
438,472 unreferenced; of 478,086 data bytes, 473,341 are referenced and
4,745 unreferenced. All 443,217 unreferenced bytes are zero in cache
storage. Zero gaps are not proven padding or unreachable: other metadata
or runtime uses may refer to them. Other backing pools, such as
`__objc_const` and `__objc_methlist`, are not covered by this audit.

`tests/test_objc_rust_literal_audit.py` independently verifies every target
classification and gap against Python cache reads and per-byte bitmaps:
1,398,187 slots and 999 pools passed in 16.77 s, using 395,020 KiB peak RSS.
Rust's survey took 2.24 s and 276,500 KiB. A class header and section
boundary are static evidence, not proof of runtime object behavior.

`objc-coverage <cache> --semantic` adds outcomes per readable slot and
retains exceptional records in `semantic_findings`. Check both `errors` and
`semantic_findings`. The 25G229 run covered 3,066,932 slots (including repeats):

- 203,741 ordinary and 225 non-lazy class slots passed class/metaclass
  name and RO_META checks, raw method, property and adoption list decoding,
  and ivar entry, offset cell and string reads. `MTLIGAccelDevice.hwInfo`
  contains a 65,671-byte Intel structure encoding. The Rust cache ivar reader
  allows 1 MiB; ordinary cache strings retain the Python 64 KiB bound.
- 58,760 protocol records decoded. Of 10,758 ordinary categories, 10,757
  resolved their class. AudioDSPGraph's `CADSPGraphThreadCounterProfiler`
  has a null target; its full record matches Python and remains partial.
  All 10 non-lazy and 29 Swift-stub category slots decoded.
- 313 standalone Swift stubs yielded context chains: 286 nominal, 24 with
  anonymous scopes and 3 with extensions. Non-nominal chains match Python;
  they do not establish Objective-C runtime names.
- Reference checks read selector strings or class/protocol names. These
  results do not certify type-parser completeness, layout semantics, full
  graph traversal, or runtime behavior. Schema 9 is unchanged.

`nested.counts` counts occurrences along the traversed paths, including
repeated lists. `nested.top_prefixes` shows up to ten frequent 160-character
prefixes per exceptional status. Repeated method and ivar signatures share
parse results. On 25G229:

| Encoding | OK | Unknown | Invalid | Truncated | Empty or missing |
|---|---:|---:|---:|---:|---:|
| Method | 3,525,275 | 3,595 | 0 | 0 | 0 |
| Extended method | 458,375 | 209 | 0 | 0 | 0 |
| Property | 1,068,278 | 434 | 0 | 81 | 596 |
| Ivar | 719,499 | 629 | 0 | 33 | 154,924 |

Missing pointees before digits and delimiters now preserve offsets and
aggregate boundaries in both parsers. For example `r^16@0:8` retains frame
size 16 and an unknown pointee. Empty ivar strings contain no type evidence.
In named aggregate fields, a quote after `@` followed by a type token
is treated as the next field label, including empty labels. Protocol
qualifiers, consecutive quoted names and final class annotations are
preserved. This assumes consistent field naming; mixed named and unnamed
members can be ambiguous. The change moved 107 invalid ivars to OK and
one to unknown.

`nested.first_issues` counts the first diagnostic per parsed non-OK
occurrence. Of 4,867 unknowns, 2,927 first report missing array elements,
1,303 missing return types, 537 missing pointees and 100 opaque builtin
placeholders. Every former unknown-token occurrence was a literal ASCII
space in a type position. [Clang's encoder](https://github.com/llvm/llvm-project/blob/llvmorg-20.1.8/clang/lib/AST/ASTContext.cpp#L8775-L8827)
uses it for multiple builtin types. Both readers consume one byte without
inferring a concrete type or skipping whitespace. `nested.unknown_tokens`
retains full encodings, diagnostics and source slots/list entries for any
remaining first `unknown_token` diagnostics; the 25G229 rerun found none.
All 114 truncations are `^` or `r^`. A first diagnostic does not rule out
additional issues in the same encoding.

All 87,791 present strong and 12,885 present weak layouts terminated within
the inventory's rounded instance-size bounds. The remaining 116,175 strong
and 191,081 weak fields were null. This checks static run lengths and
termination only; ownership and runtime-adjusted offsets remain unverified.

The AudioDSPGraph category record's symbol identifies its intended target
as `RPBHost`. Its class field is zero and that class is absent from the
cache optimization table. The standalone `categories` command reports
`intended_class_target` when a defined symbol in the extracted image
uniquely matches the category's address and name. The `class` field stays
null. Set `OBJC_TEST_AUDIODSPGRAPH_IMAGE` to the extracted image to run the
25G229 regression; it checks the unchanged raw category record against
Python. Use the cache image path
`/System/Library/PrivateFrameworks/AudioDSPGraph.framework/Versions/A/AudioDSPGraph`
with `dsc_extract extract` to build the fixture locally.

Of the 27 non-nominal Swift stub chains, four
carry naming evidence: two references to `SwiftUI._IntelligenceSupport`,
an `AMPTrackTableLockup` extension mangling, and a private MailUI mangling.
The other 23 chains have unnamed anonymous scopes.

`swift-stub-survey` reports `symbolic_extensions` for an extension name
consisting solely of a terminated direct or indirect Swift context
reference. It keeps the payload and validation, and reports the referenced
nominal Swift descriptor when readable. Both 25G229 SwiftUI copies reference
enum descriptor `0x7ffb1929ccac` (`SwiftUI._IntelligenceSupport`). The
enclosing stub chain remains non-nominal; this does not supply an Objective-C
runtime name or demangle compound symbolic names.

`textual_contexts` separately reports supported textual class manglings.
The Tahoe survey identifies the imported Objective-C class
`AMPTrackTableLockup` and preserves the private discriminator of
`MailUI.HighlightedMessageViewController`. These describe referenced or
enclosing types; the original stub chains remain non-nominal.

Clang 19 can generate nonempty legacy message references without an SDK
using `-target x86_64-apple-macos10.6 -Xclang -fobjc-dispatch-method=mixed`.
A source-authored `__DATA,__objc_dupclass` pointer linker set also decodes
after linking with `ld64.lld`. These generated executables validate the
layouts but do not provide historical runtime fixtures.
`tests/test_objc_rust_legacy_linked.py` builds both sections into one
SDK-free executable and verifies message reference stride and selector
names, as well as terminated, fixed-width and null duplicate-class slots.

[objc-opt-header]: https://github.com/apple-oss-distributions/dyld/blob/main/include/objc-shared-cache.h
[objc-markgc]: https://github.com/apple-oss-distributions/objc4/blob/objc4-928.2/markgc.cpp

Schema 8 adds image-wide `collection` records. Tahoe class ivars confirm
array count/objects at offsets 8/16 and dictionary options/count/keys/objects
at 8/16/24/32. Verify the class and bound each pointer vector within local
`__objc_arraydata`. Preserve raw options and object addresses without
recursively interpreting targets. AppKit decoded 286 arrays and 50 dictionaries;
Foundation decoded 369 and 210 respectively, without range errors.

For repeated tests on 25G229, copy the main cache and six numbered subcaches
to a fresh ignored directory and use that main file as `OBJC_TEST_CACHE`:

```bash
mkdir -m 700 temp/dyld-local
cp "$cache" "$cache".[0-9][0-9] temp/dyld-local/
export OBJC_TEST_CACHE="temp/dyld-local/${cache##*/}"
```

Set `cache` to the mounted main file first. Other builds can use different
suffixes. Staging took 71.29 s and 5.4 GiB here. The same four reference tests
fell from 83.915 s on FUSE to 3.443 s locally; the stub survey matched byte
for byte. Keep each build separate and never commit cache files.

The JSON Lines stream has a schema/version header (schema 5 adds static class
ivar layouts; schema 4 adds context-status
counts; schema 3 added standalone stub records; schema 2 added decoded type
and property attributes), Objective-C image-index
records, classes with ivars and instance/metaclass methods, protocols and
properties, category records, reachable protocol graph records, and a final
summary. Tagged lists carry resolved image records. Category contributions may
also appear in optimized class lists, so counts are not deduplicated runtime
APIs. Protocol records are deduplicated by address. Individual decode failures
appear inline or as `error` records; a nonzero summary error count causes a
nonzero exit. Fatal setup failures can terminate the stream without a summary.
The summary separately counts `unresolved_stub_names`; a nonzero count does
not change the exit status. A class-filtered scan counts unresolved stubs
before applying the filter, since their target class cannot be matched.
Standalone `__objc_stublist` records retain their section slot addresses and
are deduplicated by stub address within that list. A stub can also appear in
a category record; both roles are retained. Verified descriptor details include
non-nominal context chains or an explicit context error when decoding fails.
Unknown thunk forms remain unresolved. The `standalone_stubs` summary counts
emitted unique entries; `unresolved_standalone_stub_names` counts missing
runtime names before class filtering. Source names are not runtime names.
`standalone_stub_contexts` counts nominal, non-nominal, unresolved and
unrecognized contexts among emitted stubs. The stream describes static
metadata, not runtime loaded state.

On build 25G229, a GroupActivities unified scan emitted two standalone stubs
at `0x7ffb42fd5038` and `0x7ffb42fd5a48`, 42 classes, 3 categories, 15
protocols and zero decode errors. Both source names were recovered; neither
runtime name was established from the extracted image's symbols. The scan
took 37.39 s and 17,732 KiB on the FUSE mount.

A build 25G229 scan produced 3,144 image-index records, 2,573 classes, 68
categories and 1,031 distinct reachable protocol records, with zero reported
decode errors. Class-attached lists contain 71,878 method entries, 13,565
property entries and 2,317 protocol references, including duplicates and
category contributions. Dyld also uses shared empty method lists with flags
`3`, stride zero and count zero, and shared empty property lists with stride
and count zero; both are valid and tested.

Superclass names in the unified inventory are first resolved from the image
class list, then from cache-backed class metadata, including other subcaches.
`superclass_resolution` distinguishes root classes, image-list names,
cache-backed names, and unresolved references; failures include an error.
The standalone class inventory still resolves names only within its image.
For build 25G229 AppKit, 1,371 names came from the image class list and 1,202
from cache metadata, including `_NSSolarium` → `NSObject` and
`NSEnvironmentSceneSpecification` → `FBSSceneSpecification`. This is static
metadata, not evidence of runtime superclass realization.

Zero errors means the implemented readers decoded this input, **not** that all
Objective-C metadata formats are covered. Swift-stub names remain unresolved
when their defining symbols are missing or ambiguous, and Swift names are not
demangled; unsupported superclass representations may remain unresolved.
The tools target modern 64-bit split caches and slide-info v2, and do not
reconstruct runtime registration, load state, missing external images, or
original pre-optimization categories. Other cache versions, architectures and
less common metadata encodings need independent validation.

Layout interpretation was cross-checked against Apple's open-source
[`objc4`](https://github.com/apple-oss-distributions/objc4) runtime and
[`dyld`](https://github.com/apple-oss-distributions/dyld) source and Swift's
[Objective-C interoperability documentation](https://github.com/swiftlang/swift/blob/main/docs/ObjCInterop.md);
their source is not included in this repository.

## Host tests

`tests/test_dsc_extract.py` checks listing, AppKit extraction (segments,
sections, load-command offsets, symbol count, rebased `__got` pointer) and
subcache extraction. It skips if the cache mount is absent.

```sh
python3 tests/test_dsc_extract.py
python3 tests/test_objc_list.py
python3 tests/test_objc_inventory.py
python3 tests/test_objc_methods.py
python3 tests/test_objc_images.py
python3 tests/test_objc_metadata.py
python3 tests/test_objc_type_encoding.py
python3 tests/test_objc_property_attributes.py
python3 tests/test_objc_categories.py
python3 tests/test_objc_unified.py
python3 tests/test_objc_stub.py
python3 tests/test_objc_stub_survey.py
python3 tests/test_swift_context.py
python3 tests/test_swift_generic.py
python3 tests/test_swift_symbolic.py
```

Objective-C tests use synthetic fixtures by default. To additionally check
the specific build 25G229 image and cache, set `OBJC_TEST_CACHE` and
`OBJC_TEST_IMAGE` to their respective paths before running the tests.
For the ExtensionKit stub integration test, set `OBJC_TEST_CACHE` and
`OBJC_TEST_STUB_IMAGE` to the cache and the extracted ExtensionKit image.
Set `OBJC_TEST_GROUP_IMAGE` to the extracted GroupActivities image to test
the second accessor form.
The GroupActivities cache also validates nested and generic context decoding in
`tests/test_swift_context.py` with the same environment variables.
The same variables enable the GroupActivities generic signature test.
With `OBJC_TEST_GROUP_IMAGE`, file-backed tests also check the extracted
protocol header and symbolic references without an APFS mount. Cache-backed
symbolic tests additionally require `OBJC_TEST_CACHE`. Set
`OBJC_TEST_FOUNDATION_IMAGE` to the extracted Foundation image to check the
real pack-shape records without an APFS mount.
Set `OBJC_TEST_MAIL_IMAGE` and `OBJC_TEST_CACHE` for the MailUI anonymous-parent
stub integration test.
Set `OBJC_TEST_NEWS_IMAGE` to the extracted NewsUI2 image to test the runtime
alias and a stub without an extracted class symbol.
On the FUSE-mounted image, the synthetic-plus-integration suite took 41.55 s
and 62,628 KiB peak RSS; synthetic tests alone took 0.20 s and 15,816 KiB.
Cache pages and slide tables are cached in-process; slow FUSE opens contribute
to integration setup time, so timings depend heavily on cache storage.
The image-index mapper took 42.17 s and 13,016 KiB peak RSS on the same FUSE
mount. Its synthetic and Tahoe integration tests took 41.92 s and 17,488 KiB.
The protocol/property synthetic and Tahoe integration tests took 44.24 s and
62,676 KiB, including loading the extracted image and opening the cache set.
The category decoder took 40.68 s and 49,492 KiB; its synthetic and Tahoe
integration tests took 42.54 s and 53,516 KiB on the same FUSE mount.
The full unified scan took 44.58 s and 76,528 KiB peak RSS and wrote 16 MiB of
JSONL. Its synthetic and Tahoe end-to-end tests took 42.94 s and 70,944 KiB.
The ExtensionKit category scan took 37.21 s and 13,284 KiB; its synthetic and
Tahoe stub tests took 41.75 s and 16,752 KiB on the same FUSE mount.
With descriptor discovery, the ExtensionKit scan took 40.79 s and 13,292 KiB;
the symbol-enabled and symbol-disabled integration test took 36.90 s and
16,612 KiB.
The symbol-disabled GroupActivities category scan took 40.02 s.
Both real-image stub integration cases plus synthetic tests took 79.48 s and
16,864 KiB peak RSS.
The NewsUI2 alias integration and synthetic tests took 39.39 s and 43,008 KiB;
the exploratory cache-wide stub scan took 46.62 s and 32,332 KiB.
The synthetic and GroupActivities context tests took 38.06 s and 15,260 KiB,
including cache opening on the FUSE mount.
The GroupSession generic CLI took 39.26 s and 12,052 KiB; its initial synthetic
and cache-backed tests took 38.63 s and 15,404 KiB on the same mount.
The expanded generic-reference tests took 38.06 s and 15,636 KiB, and the
ExtensionKit unified scan took 38.26 s and 15,720 KiB; that image has no
verified nested generic category stub.
With the supervised FUSE process, the updated generic suite passed in 38.24 s
and 20,360 KiB; the symbolic suite passed in 77.51 s and 19,800 KiB.
The generic suite including pack, conditional, value and Foundation fixtures
passed 18 tests in 38.45 s and 43,784 KiB; the symbolic suite passed 9 tests in
75.73 s and 19,332 KiB.
An offline pass over the previously emitted AppKit JSONL parsed 79,826 method
type strings: 79,820 `ok` and six `unknown`; all 15,196
property-attribute occurrences reported `ok`. Occurrences include duplicates.
The updated method-only pass took 1.58 s and 14,036 KiB; statuses describe
parser support rather than proving all metadata is complete. Four unknowns
lacked return-type bytes, and two contained `[4]` without element-type bytes.
The cache-backed AppKit method suite passed in 39.64 s and 63,780 KiB.
The AppKit unified scan with superclass resolution took 48.25 s and
90,804 KiB on the same mount.
