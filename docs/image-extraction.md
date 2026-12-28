# Image extraction

`osfile/os.dmg` is a raw APFS volume (not a DMG wrapper), sealed, case-insensitive.

## Tooling

- `7z` reads the APFS tree but cannot decode `com.apple.decmpfs` compressed files
  (0-byte outputs) — not sufficient.
- `apfs-fuse` (built in `temp/apfs-fuse/build/`) mounts the volume read-only and
  transparently decompresses files via FUSE 3. Works.

## Mount

```sh
./temp/apfs-fuse/build/apfs-fuse osfile/os.dmg temp/mnt
# content is under temp/mnt/root
fusermount3 -u temp/mnt
```

## Findings

- Contains only the SystemCryptex volume: `System/` and `usr/`.
- `AppKit.framework` has no standalone binary on disk; it lives inside
  `System/Library/dyld/dyld_shared_cache_x86_64h*` (see the `.map` for offsets).
- Binaries are arm64e (e.g. `usr/lib/*.dylib`); shared cache is x86_64h.
