#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inspect the fixed generic signature of a Swift nominal descriptor."""

import argparse
import json
import sys

from cache import CacheSet
from swift_context import nominal_context
from swift_symbolic import scan_symbolic_name, validate_context_references


def metadata_read(cache, address, size):
    """Reject spans outside the 64-bit target address space before reading."""
    if address < 0 or address >= 1 << 64 or size < 0 or size > (1 << 64) - address:
        raise ValueError("metadata range outside 64-bit address space")
    return cache.read(address, size)


def symbolic_name(cache, address, max_bytes=4096):
    """Scan a symbolic name as bytes; keep partial scans and never demangle."""
    result = validate_context_references(cache, scan_symbolic_name(cache, address, max_bytes))
    result["raw_hex"] = result.pop("raw").hex()
    for reference in result["references"]:
        reference["payload_hex"] = reference.pop("payload").hex()
    return result


def validate_protocol_target(cache, address, objc):
    """Check only the static fixed header, never runtime registration or identity.

    Swift ABI Metadata.h defines a 24-byte protocol context descriptor. ObjC
    protocols use a different, runtime-specific layout, which is not decoded
    here. Even a valid Swift header does not validate its trailing records.
    """
    try:
        if objc:
            cache.read(address, 8)
            return {"status": "unknown_objc_layout"}
        flags, _, name, _, _, _ = cache.unpack("<IIiIIi", address)
    except (ValueError, OSError, OverflowError):
        return {"status": "unmapped_target"}
    details = {"descriptor_flags": hex(flags)}
    if flags & 0x1f != 3:
        details["status"] = "invalid_descriptor_kind"
    elif flags & 0xff00:
        details["status"] = "unknown_descriptor_version"
    elif not name or not 0 <= address + 8 + name < 1 << 64:
        details["status"] = "invalid_name_offset"
    else:
        try:
            first = cache.read(address + 8 + name, 1)
        except (ValueError, OSError, OverflowError):
            details["status"] = "unmapped_name"
        else:
            details["status"] = ("validated_fixed_header" if first != b"\0"
                                 else "invalid_name")
    return details


def requirement_target(cache, field, kind, raw):
    """Decode only the ABI-defined union member; never read symbolic names.

    Swift GenericContext.h and MetadataRef.h define the union and protocol
    tags. Relative offsets are signed 32-bit, based at the union field.
    Unmapped indirect slots remain explicitly unresolved.
    """
    signed = raw if raw < 0x80000000 else raw - 0x100000000
    if kind in (0, 3):
        mask = 3 if kind == 0 else 1
        indirect = bool(raw & 1)
        offset = signed & ~mask
        result = {"kind": "protocol" if kind == 0 else "conformance",
                  "indirect": indirect, "address": None}
        if kind == 0:
            result["objc"] = bool(raw & 2)
        # These pointers are non-nullable; a zero displacement is malformed.
        if not offset:
            result["status"] = "invalid_offset"
            return result
        location = field + offset
        if location < 0 or location >= 1 << 64:
            result["status"] = "invalid_address"
            return result
        if indirect:
            result["slot_address"] = hex(location)
            try:
                location = cache.pointer(location)
            except (ValueError, OSError, OverflowError):
                result["status"] = "unmapped_slot"
                return result
            if not location:
                result["status"] = "null_pointer"
                return result
        result["address"] = hex(location)
        result["status"] = "pointer_read" if indirect else "address_computed"
        if kind == 0:
            # Keep reference resolution and fixed-layout validation distinct.
            result["validation"] = validate_protocol_target(cache, location,
                                                            result["objc"])
        return result
    if kind in (1, 2, 4):
        location = field + signed
        valid = signed != 0 and 0 <= location < 1 << 64
        result = {"kind": "symbolic_mangled_type",
                  "address": hex(location) if valid else None,
                  "status": "address_computed" if valid else "invalid_offset" if not signed
                  else "invalid_address"}
        if valid:
            result["symbolic_name"] = symbolic_name(cache, location)
        return result
    if kind == 31:
        return {"kind": "layout", "value": raw}
    if kind == 5:
        return {"kind": "inverted_protocols", "generic_parameter_index": raw & 0xffff,
                "protocols_raw": hex(raw >> 16)}
    return {"kind": "unknown"}


def pack_shapes(cache, address, parameters, requirements):
    """Read ABI pack shape records, preserving unknown kinds and unused words."""
    metadata_read(cache, address, 4)
    count, classes = cache.unpack("<HH", address)
    metadata_read(cache, address + 4, count * 8)
    expected = sum(p["kind_raw"] == 1 and p["key_argument"] for p in parameters)
    expected += sum(r["pack_requirement"] and r["key_argument"] for r in requirements)
    violations = []
    if count != expected:
        violations.append("pack_count_mismatch")
    records = []
    last_indices = {}
    seen_witness = False
    for i in range(count):
        record_address = address + 4 + i * 8
        kind, index, shape, unused = cache.unpack("<HHHH", record_address)
        issues = []
        if shape >= classes:
            issues.append("shape_class_out_of_range")
        if kind == 0 and seen_witness:
            issues.append("metadata_after_witness_table")
        if kind == 1:
            seen_witness = True
        if kind in (0, 1):
            if kind in last_indices and index < last_indices[kind]:
                issues.append("index_out_of_order")
            last_indices[kind] = index
        records.append({"address": hex(record_address),
                        "kind": {0: "metadata", 1: "witness_table"}.get(kind, "unknown"),
                        "kind_raw": kind, "index": index, "shape_class": shape,
                        "unused": unused, "invariant_violations": issues})
    return {"address": hex(address), "pack_count": count,
            "shape_class_count": classes, "expected_pack_count": expected,
             "invariant_violations": violations, "records": records}


def requirement_records(cache, address, count):
    """Decode both ordinary and conditional ABI requirement descriptors."""
    metadata_read(cache, address, count * 12)
    kinds = {0: "protocol", 1: "same_type", 2: "base_class",
             3: "same_conformance", 4: "same_shape",
             5: "inverted_protocols", 31: "layout"}
    records = []
    for index in range(count):
        record = address + index * 12
        req_flags, subject_rel, target_raw = cache.unpack("<IiI", record)
        subject = record + 4 + subject_rel if subject_rel else None
        valid_subject = subject is not None and 0 <= subject < 1 << 64
        records.append({
            "address": hex(record), "flags": hex(req_flags),
            "kind": kinds.get(req_flags & 0x1f, "unknown"),
            "kind_raw": req_flags & 0x1f,
            "key_argument": bool(req_flags & 0x80),
            "pack_requirement": bool(req_flags & 0x20),
            "value_requirement": bool(req_flags & 0x100),
            "subject_address": hex(subject) if valid_subject else None,
            "subject_symbolic_name": symbolic_name(cache, subject) if valid_subject else None,
            "target_raw": hex(target_raw),
            "target": requirement_target(cache, record + 8, req_flags & 0x1f,
                                         target_raw),
        })
    return records


def conditional_inverted_protocols(cache, address):
    """Read the bitset, cumulative counts, and aligned requirement array.

    Layout and cumulative ordering: swift/ABI/GenericContext.h,
    TrailingGenericContextObjects (swiftlang/swift).
    """
    metadata_read(cache, address, 2)
    bits, = cache.unpack("<H", address)
    count = bits.bit_count()
    metadata_read(cache, address + 2, count * 2)
    counts = [cache.unpack("<H", address + 2 + i * 2)[0]
              for i in range(count)]
    if any(a > b for a, b in zip(counts, counts[1:])):
        raise ValueError("decreasing conditional requirement counts")
    start = (address + 2 + count * 2 + 3) & ~3
    records = requirement_records(cache, start, counts[-1] if counts else 0)
    groups = []
    previous = 0
    for bit, end in zip((i for i in range(16) if bits & (1 << i)), counts):
        groups.append({"protocol_bit": bit, "cumulative_requirement_count": end,
                       "requirements": records[previous:end]})
        previous = end
    return ({"address": hex(address), "protocols_raw": hex(bits),
             "requirement_counts": counts, "requirements_address": hex(start),
             "requirements": records, "groups": groups},
            start + len(records) * 12)


def generic_values(cache, address, parameters):
    """Read value *types*, not runtime values (GenericContext.h)."""
    metadata_read(cache, address, 4)
    count, = cache.unpack("<I", address)
    metadata_read(cache, address + 4, count * 4)
    records = []
    for i in range(count):
        record = address + 4 + i * 4
        raw, = cache.unpack("<I", record)
        records.append({"address": hex(record), "type_raw": raw,
                        "type": "Int" if raw == 0 else "unknown"})
    expected = sum(p["kind_raw"] == 2 for p in parameters)
    return {"address": hex(address), "value_count": count,
            "expected_value_count": expected,
            "invariant_violations": (["value_count_mismatch"]
                                     if count != expected else []),
            "records": records}


def generic_signature(cache, address):
    """Decode nominal generic header, parameter bytes and requirement records.

    Raw union words are preserved alongside conservative target decoding.
    Pack shape records describe argument layout, not concrete arguments.
    Conditional requirements and value descriptors do not describe values.
    """
    metadata_read(cache, address, 4)
    flags, = cache.unpack("<I", address)
    kind = flags & 0x1f
    fixed_sizes = {16: 44, 17: 28, 18: 28}
    if kind not in fixed_sizes or flags & 0xff00:
        raise ValueError("unsupported Swift nominal descriptor")
    if not flags & 0x80:
        return None
    header = address + fixed_sizes[kind]
    metadata_read(cache, header, 16)
    cache_rel, pattern_rel, params, requirements, key_args, header_flags = (
        cache.unpack("<iiHHHH", header))
    parameter_start = header + 16
    # Read arrays before interpreting them, so truncated input cannot yield a
    # silently partial signature. Counts are 16-bit fields in the ABI.
    raw_params = metadata_read(cache, parameter_start, params)
    requirement_start = (parameter_start + params + 3) & ~3
    param_kinds = {0: "type", 1: "type_pack", 2: "value"}
    param_records = [{"raw": value, "kind": param_kinds.get(value & 0x3f, "unknown"),
                      "kind_raw": value & 0x3f, "key_argument": bool(value & 0x80),
                      "reserved_bits": value & 0x40} for value in raw_params]
    req_records = requirement_records(cache, requirement_start, requirements)
    cursor = requirement_start + requirements * 12
    pack_shape = (pack_shapes(cache, cursor,
                              param_records, req_records)
                  if header_flags & 1 else None)
    if pack_shape is not None:
        cursor += 4 + pack_shape["pack_count"] * 8
    conditional = None
    if header_flags & 2:
        conditional, cursor = conditional_inverted_protocols(cache, cursor)
    values = generic_values(cache, (cursor + 3) & ~3, param_records) if header_flags & 4 else None
    return {
        "descriptor_address": hex(address), "header_address": hex(header),
        "instantiation_cache_address": hex(header + cache_rel) if cache_rel else None,
        "pattern_address": hex(header + 4 + pattern_rel) if pattern_rel else None,
        "parameter_count": params, "requirement_count": requirements,
        "key_argument_count": key_args, "header_flags": hex(header_flags),
        "unknown_header_flags": hex(header_flags & ~7),
        "parameters": param_records, "requirements": req_records,
        "pack_shape": pack_shape,
        "conditional_inverted_protocols": conditional, "generic_values": values,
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
