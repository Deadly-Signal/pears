# pears

Clean-room reimplementation of macOS 26 (Tahoe) AppKit and supporting OS
services for pearOS, targeting x86-64.

## Layout

| Path | Purpose |
|------|---------|
| `AppKit/` | AppKit reimplementation (MIT) |
| `docs/` | Component notes and reverse-engineering findings |
| `tools/dsc-extract/` | Lightweight C++23 dyld shared cache extractor (MIT) |
| `tools/objc-list/` | Inspect tagged Objective-C relative list-of-lists |
| `tests/` | Host sanity tests |
| `osfile/` | Cached Apple image (`os.dmg`, APFS) — never committed |
| `temp/` | Build/tool cache, mounted image, extracted files — never committed |

## Progress

| Component | Status |
|-----------|--------|
| Image extraction tooling | `██████████` 100% (apfs-fuse mount + dsc-extract verified) |
| AppKit extraction | `██████████` 100% (standalone Mach-O verified with llvm + borer) |
| Objective-C metadata | `████░░░░░░` 40% estimated (schema 8: references, literals, non-lazy classes, method/property encodings, ivar layouts and Swift contexts; other formats pending) |
| Tahoe AppKit collection literals | `██████████` 100% of 336 observed array and dictionary pointer vectors decoded |
| Tahoe AppKit number literals | `██████████` 100% of 550 observed integer, double and float records decoded |
| AppKit framework | `░░░░░░░░░░` 0% |

## Image

`osfile/os.dmg` is a raw APFS volume (`CheerSecurityFizz25G229.x86_64SystemCryptex`,
macOS 26.7 build 25G229). See `docs/image-extraction.md`.

## Tools

```sh
./tools/dsc-extract/build.sh
./tools/dsc-extract/build/dsc_extract list <cache-main> [filter]
./tools/dsc-extract/build/dsc_extract extract <cache-main> <image-path> <output>
python3 tools/objc-list/inspect.py <cache-file> <tagged-pointer>
python3 tools/objc-list/inventory.py <extracted-image> [--class <name>]
python3 tools/objc-list/methods.py <cache-main> --image <extracted-image> --class <name>
python3 tools/objc-list/images.py <cache-main> [--index <number>]
python3 tools/objc-list/metadata.py <cache-main> --image <extracted-image> --class <name>
python3 tools/objc-list/categories.py <cache-main> --image <extracted-image> [--class <name>]
python3 tools/objc-list/unified.py <cache-main> --image <extracted-image> > <output.jsonl>
python3 tools/objc-list/stub_survey.py <cache-main> > <survey.json>
python3 tools/objc-list/swift_generic.py <cache-main> <descriptor-vm-address>
```

## Tests

```sh
python3 tests/test_dsc_extract.py
python3 tests/test_objc_list.py
python3 tests/test_objc_inventory.py
python3 tests/test_objc_references.py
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
