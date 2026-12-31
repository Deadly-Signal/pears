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

## Results

| Command | Result |
| --- | --- |
| `cargo test --quiet --manifest-path tools/objc-list-rs/Cargo.toml` | 19 passed, 0 failed |
| `python3 -m unittest tests.test_objc_list` | 4 passed |

The Rust test run previously emitted an unused-function warning for
`valid_structure_ptr` in `objc_salvage.rs`. That unused helper has been
removed; rerun the command above to verify a warning-free build.

## Parity boundary

Both implementations contain Swift context, symbolic-name, generic-signature,
stub, literal, and schema-9 paths. The two commands above validate only the
shared bounded list-decoding fixture and Rust unit tests; they do **not**
establish byte-for-byte parity for Swift generic trailing metadata, full
schema-9 JSONL, or literal metadata. A meaningful Rust-versus-Python timing
comparison needs a valid extracted Mach-O plus compatible local cache fixture.
No such binary fixture is checked into the allowed test scope, so reporting
timings here would be misleading. Output comparison should use parsed,
selected metadata fields rather than retain the potentially large full
inventory streams.
