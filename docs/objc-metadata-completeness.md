# Objective-C metadata completeness

## Scope and definition of completion

For the local macOS 26.7 (Tahoe, build 25G229) x86-64h split dyld shared cache,
Objective-C metadata is complete when:

1. every root pointer slot in all 11 root section families decodes without
   errors (including subcache targets, tagged relative lists, protocols,
   properties, categories and Swift stub lists);
2. every reachable backing-pool record, string and literal is decoded and its
   bytes accounted for;
3. every unreferenced byte in an Objective-C backing pool is either zero,
   a valid salvaged Objective-C record/string, or proven foreign
   metadata from Swift classes sharing `__objc_const`/`__objc_data`;
4. all type-encoding occurrences are parsed or classified with first-cause
   diagnostics (missing source information is preserved, never guessed).

`objc-pool-audit <cache>` proves conditions 2 and 3 and complements
`objc-coverage <cache> --semantic` (condition 1 and type encodings) and
`literal-audit <cache>` (literal target/pool accounting).

## Cache-wide result (build 25G229)

`objc-pool-audit` walked every class, metaclass, category, protocol, reference
and literal record in 3,625 images:

| Metric | Bytes / count |
|---|---:|
| Backing-pool sections | 21,164 |
| Backing-pool bytes | 299,238,390 |
| Reachable referenced bytes | 219,580,379 |
| Salvaged unreachable Objective-C bytes | 73,032,074 |
| Remaining zero bytes | 5,596,897 |
| Nonzero Swift metadata bytes in shared pools | 1,029,040 |
| Residual Swift gaps validated | **23,643 / 23,643** |
| Unclassified Objective-C bytes | **0** |
| Findings / walk errors | **0 / 0** |

Salvaged unreachable Objective-C detail (records/strings that exist in backing
pools but are not reachable from any root slot; mostly pre-optimization method
lists, selector/type strings and protocol copies left by the cache builder):

| Kind | Count |
|---|---:|
| String-pool entries (selector/class/type) | 2,170,700 |
| `_OBJC_EHTYPE` records | 41 |
| Protocol lists | 113,616 |
| Method lists | 43,121 |
| String-pointer arrays | 22,446 |
| Property lists | 12,068 |
| Legacy vtables and libdispatch vtable tails | 22 |
| Class-RO records | 6,067 |
| Ivar lists | 4,502 |

Root-slot coverage from `objc-coverage --semantic` (3,066,932 slot visits,
zero errors): 203,741 classlist + 225 nlclslist entries, 10,758 catlist + 10
nlcatlist + 29 catlist2, 58,760 protolist, 313 stublist, 2,653,257 selrefs,
1,313 classrefs, 120,337 superrefs, 18,189 protorefs. One AudioDSPGraph
category has a null class target (symbol hint `RPBHost`); non-nominal Swift
stubs are 24 anonymous + 3 extension.

Literal records: all 169,272 constant objects (54,688 int, 877 float, 9,561
double, 40,807 array, 62,687 dictionary, 651 data, 1 date) passed geometry and
class checks; all 1,398,187 vector slots and 473,341 data bytes are accounted
for. Unreferenced bytes in `__objc_arraydata`/`__objc_databytes` are zero.

Type encodings: 3,525,275 method, 458,375 extended-method, 1,068,278 property
and 719,499 ivar occurrences parsed with zero unknown tokens and zero invalid
statuses. Non-OK statuses are source-incomplete encodings (e.g. missing return
type `16@0:8`, missing array element `[4]`, omitted pointee in `^`/`r^`), not
parser gaps; `nested.first_issues` accounts for each.

## How shared sections are validated

The original audit attributed 49,734 residual gaps to Swift by section name.
The revised audit re-walks the cache and requires evidence for each remaining
gap; changed Objective-C record sizes and salvage boundaries change the gap
count. Unsupported bytes produce findings and are counted as unclassified.
On 25G229 the audit took about 15 seconds and attributed 3,400 nonzero Swift
bytes in `__objc_const` and 1,025,640 in `__objc_data`:

| Evidence | Gaps |
|---|---:|
| Bounded Swift class object | 23,425 |
| Resilient class relocation pattern | 72 |
| Symbol-backed generic specialization template | 146 |

- [objc4 `class_ro_t`](https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-runtime-new.h)
  includes an eight-byte initializer pointer when `RO_HAS_SWIFT_INITIALIZER`
  is set. The audit accounts for it as Objective-C in both reachable and
  salvaged records, and checks both mixed pools for Objective-C records.
  AppKit's `ReplacementAnimationCapableSingleLineLabel` RO at
  `0x7ff843b63d98`, for example, has flags `0x1c4` and an initializer at
  offset 72. [Exception records](https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-exception.mm)
  require the vtable's canonical `id` backlink, which rules out other
  pointer triples.
- [Swift ABI class metadata](https://github.com/swiftlang/swift/blob/main/include/swift/ABI/Metadata.h)
  establishes bounded object extents from `class_t` Swift bits, class size,
  address point and the class descriptor. Resilient patterns must resolve
  their relative code and data fields, including the named RO and metaclass
  pair. Generic-specialization templates require matching Mach-O section
  symbols and validated layout and bounds. Validated class and pattern
  extents take priority over Objective-C salvage heuristics.
- Symbol lookups use each image's cache `LC_SYMTAB` in its owning `__LINKEDIT`
  subcache. A nearest-symbol name alone is only a diagnostic. For example,
  AppKit `FaceCell` has a structurally valid Swift class near
  `NSAccessibilityCustomAction`, even though the preceding class symbol names
  the unrelated Objective-C class.

This verifies ownership of the residual Swift bytes. Decoding the Swift
metadata payload remains a separate workstream.

## Cache/format limits

This certifies the Tahoe 25G229 x86-64h modern split cache with slide-info v2.
`__objc_dupclass` and `__objc_msgrefs` do not occur in this cache. The host
tests validate a linked x86-64 Mach-O with a synthetic duplicate-class
linker set and Clang-emitted message references. Shipped legacy executables
and rebased images are tracked separately in `todo.md`. The static audit
covers ivar-layout bytecode and literal targets as stored; runtime-dependent
ivar layouts, live literal behavior, registration and protocol identity,
and other cache formats and ABIs are outside this result.
