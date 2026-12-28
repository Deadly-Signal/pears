# pears

Clean-room reimplementation of macOS 26 (Tahoe) AppKit and supporting OS
services for pearOS, targeting x86-64.

## Layout

| Path | Purpose |
|------|---------|
| `AppKit/` | AppKit reimplementation (MIT) |
| `docs/` | Component notes and reverse-engineering findings |
| `osfile/` | Cached Apple image (`os.dmg`, APFS) — never committed |
| `temp/` | Build/tool cache, mounted image, extracted files — never committed |

## Progress

| Component | Status |
|-----------|--------|
| Image extraction tooling | `██████████` 100% (apfs-fuse verified) |
| AppKit framework | `░░░░░░░░░░` 0% |

## Image

`osfile/os.dmg` is a raw APFS volume (`CheerSecurityFizz25G229.x86_64SystemCryptex`,
macOS 26.7 build 25G229). See `docs/image-extraction.md`.
