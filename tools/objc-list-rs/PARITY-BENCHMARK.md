# objc-list Rust/Python parity and benchmark pass

License: MIT

## Reproduction

Run from the repository root:

```sh
cargo test --quiet --manifest-path tools/objc-list-rs/Cargo.toml
python3 -m unittest tests.test_objc_list
```

The Python tests construct a 256-byte local cache fixture in memory; they
exercise signed relative list offsets, image indices, untagged-pointer
rejection, truncated entries, and invalid entry sizes. Rust's unit tests use
small in-memory fixtures and validate the Rust decoder components.

## Test results

| Command | Result |
| --- | --- |
| `cargo test --quiet --manifest-path tools/objc-list-rs/Cargo.toml` | 19 passed, 0 failed |
| `python3 -m unittest tests.test_objc_list` | 4 passed |

The Rust test run previously emitted an unused-function warning for
`valid_structure_ptr` in `objc_salvage.rs`. That unused helper has been
removed; rerun the command above to verify a warning-free build.

## Comparative workload

Host used: Linux x86-64. The local Tahoe x86_64h dyld cache and extracted
AppKit Mach-O are untracked fixtures under `temp/`; neither is part of this
change. Build once with:

```sh
cargo build --quiet --manifest-path tools/objc-list-rs/Cargo.toml
```

The bounded `NSView` run (3,178 JSONL records, 4,661,386 Python output bytes
and 4,195,270 Rust output bytes) used these exact commands:

```sh
/usr/bin/time -f 'python elapsed=%e s maxrss=%M KiB' -o /tmp/opencode/objc-python.time \
  python3 tools/objc-list/unified.py temp/dyld-local/dyld_shared_cache_x86_64h \
  --image temp/extracted/AppKit --class NSView \
  > /tmp/opencode/objc-python.jsonl
/usr/bin/time -f 'rust elapsed=%e s maxrss=%M KiB' -o /tmp/opencode/objc-rust.time \
  tools/objc-list-rs/target/debug/objc-list \
  temp/dyld-local/dyld_shared_cache_x86_64h --image temp/extracted/AppKit \
  --class NSView > /tmp/opencode/objc-rust.jsonl
```

Observed times were Python 1.54 s / 80,944 KiB max RSS and Rust 1.94 s /
82,064 KiB. Comparing parsed records with JSON object keys sorted found
3,178/3,178 exact matches, with zero Python-only or Rust-only records.

A full-AppKit run also completed with the same command lines minus
`--class NSView`. It emitted 51,575 records in both implementations, including
336 collection and 550 number literal records. The full streams matched
exactly after JSON key-order normalization (51,575 common, zero unique on
either side). Python took 30.99 s / 113,584 KiB; Rust took 64.36 s /
104,680 KiB. Output sizes were 117,418,497 bytes and 105,298,119 bytes,
respectively. These full outputs were kept only in `/tmp/opencode` for
comparison and should not be committed.

## Parity boundary

The full-AppKit workload checks schema-9 class, category, protocol, reference,
collection-literal, and number-literal records for this fixture. It does not
exercise every standalone literal command or every malformed-input branch.
Swift generic signatures in both implementations currently report
`trailing_generic_metadata_decoded: false`; this is a shared not-implemented
boundary, not a Rust/Python parity difference. The workload contains no
concrete mismatch justifying a behavioral code change. Dedicated synthetic
tests for Swift generic trailing records and broader malformed metadata are
still absent.
