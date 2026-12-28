# pears

Clean-room reimplementation of macOS 26 (Tahoe) AppKit and supporting OS
services for pearOS, targeting x86-64.

## Layout

| Path | Purpose |
|------|---------|
| `AppKit/` | AppKit reimplementation (MIT) |
| `docs/` | Component notes and reverse-engineering findings |
| `tools/dsc-extract/` | Lightweight C++23 dyld shared cache extractor (MIT) |
| `tests/` | Host sanity tests |
| `osfile/` | Cached Apple image (`os.dmg`, APFS) — never committed |
| `temp/` | Build/tool cache, mounted image, extracted files — never committed |

## Progress

| Component | Status |
|-----------|--------|
| Image extraction tooling | `██████████` 100% (apfs-fuse mount + dsc-extract verified) |
| AppKit extraction | `██████████` 100% (standalone Mach-O verified with llvm + borer) |
| AppKit framework | `░░░░░░░░░░` 0% |

## Image

`osfile/os.dmg` is a raw APFS volume (`CheerSecurityFizz25G229.x86_64SystemCryptex`,
macOS 26.7 build 25G229). See `docs/image-extraction.md`.

## Tools

```sh
./tools/dsc-extract/build.sh
./tools/dsc-extract/build/dsc_extract list <cache-main> [filter]
./tools/dsc-extract/build/dsc_extract extract <cache-main> <image-path> <output>
```

## Tests

```sh
python3 tests/test_dsc_extract.py
```
