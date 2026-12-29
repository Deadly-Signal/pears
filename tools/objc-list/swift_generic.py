#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inspect the fixed generic signature of a Swift nominal descriptor."""

import argparse
import json
import sys

from cache import CacheSet
from swift_context import nominal_context


def generic_signature(cache, address):
    """Decode nominal generic header, parameter bytes and requirement records.

    References in requirement unions remain raw: Swift symbolic names may
    contain embedded zero bytes, and protocol references have tagged forms.
    Extra trailing pack/value metadata is not interpreted.
    """
    flags, = cache.unpack("<I", address)
    kind = flags & 0x1f
    fixed_sizes = {16: 44, 17: 28, 18: 28}
    if kind not in fixed_sizes or flags & 0xff00:
        raise ValueError("unsupported Swift nominal descriptor")
    if not flags & 0x80:
        return None
    header = address + fixed_sizes[kind]
    cache_rel, pattern_rel, params, requirements, key_args, header_flags = (
        cache.unpack("<iiHHHH", header))
    parameter_start = header + 16
    # Read arrays before interpreting them, so truncated input cannot yield a
    # silently partial signature. Counts are 16-bit fields in the ABI.
    raw_params = cache.read(parameter_start, params)
    requirement_start = (parameter_start + params + 3) & ~3
    cache.read(requirement_start, requirements * 12)
    param_kinds = {0: "type", 1: "type_pack", 2: "value"}
    req_kinds = {0: "protocol", 1: "same_type", 2: "base_class",
                 3: "same_conformance", 4: "same_shape",
                 5: "inverted_protocols", 31: "layout"}
    param_records = [{"raw": value, "kind": param_kinds.get(value & 0x3f, "unknown"),
                      "kind_raw": value & 0x3f, "key_argument": bool(value & 0x80),
                      "reserved_bits": value & 0x40} for value in raw_params]
    req_records = []
    for index in range(requirements):
        record = requirement_start + index * 12
        req_flags, subject_rel, target_raw = cache.unpack("<IiI", record)
        req_records.append({
            "address": hex(record), "flags": hex(req_flags),
            "kind": req_kinds.get(req_flags & 0x1f, "unknown"),
            "kind_raw": req_flags & 0x1f,
            "key_argument": bool(req_flags & 0x80),
            "pack_requirement": bool(req_flags & 0x20),
            "value_requirement": bool(req_flags & 0x100),
            "subject_address": hex(record + 4 + subject_rel) if subject_rel else None,
            "target_raw": hex(target_raw),
        })
    return {
        "descriptor_address": hex(address), "header_address": hex(header),
        "instantiation_cache_address": hex(header + cache_rel) if cache_rel else None,
        "pattern_address": hex(header + 4 + pattern_rel) if pattern_rel else None,
        "parameter_count": params, "requirement_count": requirements,
        "key_argument_count": key_args, "header_flags": hex(header_flags),
        "parameters": param_records, "requirements": req_records,
        "trailing_generic_metadata_decoded": False,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache")
    parser.add_argument("descriptor", type=lambda value: int(value, 0),
                        help="nominal descriptor VM address")
    args = parser.parse_args()
    try:
        with CacheSet(args.cache) as cache:
            result = {"context": nominal_context(cache, args.descriptor),
                      "generic_signature": generic_signature(cache, args.descriptor)}
        print(json.dumps(result, indent=2))
    except (OSError, ValueError, OverflowError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
