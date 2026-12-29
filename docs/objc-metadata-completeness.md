# Objective-C metadata completeness

## Scope and definition of completion

For the local macOS 26.7 (Tahoe, build 25G229) x86-64h split dyld shared cache,
Objective-C metadata is complete when:

1. every root pointer slot in all 11 root section families decodes without
   errors (including subcache targets, tagged relative lists, protocols,
   properties, categories and Swift stub lists);
2. every reachable backing-pool record, string and literal is decoded and its
   bytes accounted for;
3. every unreferenced byte in an Objective-C backing pool is either zero
   padding, a valid salvaged Objective-C record/string, or proven foreign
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
| Reachable referenced bytes | 219,492,211 |
| Salvaged unreachable Objective-C bytes | 74,075,834 |
| Zero padding bytes | 5,274,076 |
| Foreign Swift metadata bytes in shared pools | 396,269 |
| Unclassified Objective-C bytes | **0** |
| Findings / walk errors | **0 / 0** |

Salvaged unreachable Objective-C detail (records/strings that exist in backing
pools but are not reachable from any root slot; mostly pre-optimization method
lists, selector/type strings and protocol copies left by the cache builder):

| Kind | Count |
|---|---:|
| String-pool entries (selector/class/type) | 2,170,700 |
| `_OBJC_EHTYPE` records | 56,391 |
| Protocol lists | 113,752 |
| Method lists | 42,965 |
| String-pointer arrays | 47,924 |
| Property lists | 12,076 |
| Legacy vtables | 7,580 |
| Class-RO records | 5,085 |
| Ivar lists | 4,502 |
| Stubs | 1,067 |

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

## Foreign Swift metadata in shared sections

The 396,269 foreign bytes are confined to `__objc_const` (733 bytes) and
`__objc_data` (395,536 bytes). Swift class metadata and Swift-specific fields
are emitted into these sections and are not part of the Objective-C root
graph. Extracted-image symbols confirm samples: Foundation
`0x7ff843a49958` lies in the Swift class metadata for
`_$sSo16NSOperationQueueC10FoundationE19DelayReadyOperation...CMf`; AppKit
`0x7ff843b63e38` lies in metadata for
`__DATA__TtC6AppKit42ReplacementAnimationCapableSingleLineLabel`. Swift
metadata decoding remains the separate Swift workstream.

## Cache/format limits

This certifies the Tahoe 25G229 x86-64h modern split cache with slide-info v2.
Executable-only `__objc_dupclass` and `__objc_msgrefs` sections do not occur in
this cache; their layouts are validated with linked compiler-generated
fixtures. Runtime registration state, canonical runtime protocol identity and
other cache architectures/ABIs remain outside static completion.
