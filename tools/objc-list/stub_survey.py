#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Survey static Swift stub-list contexts in a modern split dyld cache."""

import argparse
from collections import Counter
import json
import struct
import sys

from cache import CacheSet
from images import image_paths
from swift_stub import descriptor_details
from swift_context import nominal_context
from swift_symbolic import scan_symbolic_name, textual_class_context, validate_context_references


def symbolic_extensions(cache, detail):
    results = []
    for context in ((detail or {}).get("context_chain") or {}).get("contexts", []):
        name = context.get("extended_context") or {}
        if (context["kind"] != "extension" or name.get("status") != "terminated"
                or not name.get("has_symbolic_references") or len(name["raw_hex"]) != 10):
            continue
        address = int(name["address"], 16)
        scan = validate_context_references(cache, scan_symbolic_name(cache, address, 6))
        refs = scan["references"]
        if scan["status"] != "terminated" or len(refs) != 1 or refs[0]["marker"] not in (1, 2):
            continue
        ref = dict(refs[0])
        ref["payload_hex"] = ref.pop("payload").hex()
        validation = ref.get("validation", {})
        nominal = None
        if (validation.get("status") == "validated_context_header"
                and validation["kind"] in ("class", "struct", "enum")):
            try:
                nominal = nominal_context(cache, int(validation["descriptor_address"], 16))
            except (ValueError, OSError, OverflowError, struct.error):
                pass
        results.append({"extension_descriptor": context["address"], "reference": ref,
                        "referenced_swift_descriptor": nominal})
    return results


def cache_sections(cache, header):
    """Yield segment, section, address and length from bounded load commands."""
    magic, _, _, _, commands, command_bytes, _, _ = cache.unpack("<IiiIIIII", header)
    if magic != 0xfeedfacf:
        raise ValueError("expected 64-bit little-endian Mach-O")
    data = cache.read(header + 32, command_bytes)
    offset = 0
    for _ in range(commands):
        if offset + 8 > len(data):
            raise ValueError("truncated load command")
        cmd, size = struct.unpack_from("<II", data, offset)
        if size < 8 or offset + size > len(data):
            raise ValueError("invalid load command size")
        if cmd == 0x19:
            if size < 72:
                raise ValueError("truncated segment command")
            count, = struct.unpack_from("<I", data, offset + 64)
            if count > (size - 72) // 80:
                raise ValueError("truncated section table")
            for index in range(count):
                section = offset + 72 + index * 80
                name = data[section:section + 16].split(b"\0", 1)[0]
                segment = data[section + 16:section + 32].split(b"\0", 1)[0]
                address, length = struct.unpack_from("<QQ", data, section + 32)
                yield segment, name, address, length
        offset += size


def stub_slots(cache, header):
    """Find stub-list section slots in one cache image."""
    slots = []
    for segment, name, address, length in cache_sections(cache, header):
        if name != b"__objc_stublist" or not segment.startswith(b"__DATA"):
            continue
        if length % 8:
            raise ValueError("invalid stub-list section size")
        cache.read(address, length)
        slots.extend(range(address, address + length, 8))
    return slots


def survey(cache):
    """Report every non-nominal or unresolved entry, retaining errors."""
    counts = Counter()
    findings = []
    errors = []
    paths = image_paths(cache)
    for header, names in paths.items():
        try:
            slots = stub_slots(cache, header)
        except (ValueError, OSError, OverflowError, struct.error) as error:
            errors.append({"image_address": hex(header), "paths": names, "error": str(error)})
            continue
        if slots:
            counts["images_with_stub_lists"] += 1
        for slot in slots:
            try:
                stub = cache.pointer(slot)
                if not stub:
                    raise ValueError("null stub pointer")
                marker, = cache.unpack("<Q", stub)
                if not 1 <= marker <= 15:
                    raise ValueError(f"invalid stub marker {marker:#x}")
                initializer = cache.pointer(stub + 8)
                detail = descriptor_details(cache, initializer)
                status = detail["context_status"] if detail else "unrecognized"
                counts[status] += 1
                counts["entries"] += 1
                if status != "nominal":
                    finding = {"paths": names, "slot": hex(slot),
                                     "stub": hex(stub), "initializer": hex(initializer),
                                     "status": status, "descriptor_details": detail}
                    extensions = symbolic_extensions(cache, detail)
                    if extensions:
                        finding["symbolic_extensions"] = extensions
                    contexts = ((detail or {}).get("context_chain") or {}).get("contexts", [])
                    textual = [evidence for context in contexts
                               if (evidence := textual_class_context(context)) is not None]
                    if textual:
                        finding["textual_contexts"] = textual
                    findings.append(finding)
            except (ValueError, OSError, OverflowError, struct.error) as error:
                errors.append({"paths": names, "slot": hex(slot), "error": str(error)})
    return {"image_count": len(paths), "counts": dict(counts),
            "findings": findings, "errors": errors}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld shared cache")
    args = parser.parse_args()
    try:
        with CacheSet(args.cache) as cache:
            result = survey(cache)
        print(json.dumps(result, indent=2, ensure_ascii=True))
        return 1 if result["errors"] else 0
    except (ValueError, OSError, OverflowError, struct.error) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
