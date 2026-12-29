# SPDX-License-Identifier: MIT
"""Read x86-64 NSConstantArray and NSConstantDictionary pointer vectors."""

from functools import lru_cache
import struct

from categories import class_reference
from objc_sections import tables


FORMATS = {"__objc_arrayobj": (24, "NSConstantArray"),
           "__objc_dictobj": (40, "NSConstantDictionary")}


def collections_in_image(image, cache):
    """Follow only local array-data spans; leave referenced objects opaque."""
    spans = tables(image, ("__objc_arraydata",))

    @lru_cache(maxsize=64)
    def name(isa):
        return class_reference(cache, isa, "objc")["name"]

    def vector(pointer, count):
        if not count:
            return []
        size = count * 8
        if not pointer or pointer % 8 or not any(
                base <= pointer and pointer + size <= base + length
                for _, _, base, length in spans):
            raise ValueError(f"invalid array-data range at {pointer:#x}")
        return [hex(value) if value else None for value, in
                struct.iter_unpack("<Q", image.read(pointer, size))]

    for segment, section, start, length in tables(image, FORMATS):
        stride, expected = FORMATS[section]
        if length % stride:
            raise ValueError(f"invalid {segment},{section} size")
        for address in range(start, start + length, stride):
            raw = image.read(address, stride)
            isa, = struct.unpack_from("<Q", raw)
            row = {"section": f"{segment},{section}", "address": hex(address),
                   "isa_address": hex(isa), "raw_hex": raw.hex()}
            try:
                if not isa or name(isa) != expected:
                    raise ValueError(f"expected {expected} at isa {isa:#x}")
                row["class_name"] = expected
                if section == "__objc_dictobj":
                    options, count, keys, objects = struct.unpack_from("<QQQQ", raw, 8)
                    row.update(options=options, keys_address=hex(keys))
                else:
                    count, objects = struct.unpack_from("<QQ", raw, 8)
                row.update(count=count, objects_address=hex(objects))
                row["objects"] = vector(objects, count)
                if section == "__objc_dictobj":
                    row["keys"] = vector(keys, count)
            except (ValueError, OSError, OverflowError) as error:
                row["error"] = str(error)
            yield row
