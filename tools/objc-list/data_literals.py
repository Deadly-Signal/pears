# SPDX-License-Identifier: MIT
"""Static NSConstantData and NSConstantDate records in rebased x86-64 images."""

import math
import struct

from categories import class_reference
from objc_sections import tables


FORMATS = {"__objc_dataobj": (24, "NSConstantData"),
           "__objc_dateobj": (16, "NSConstantDate")}


def data_literals(image, cache):
    """Preserve bytes exactly, including embedded zeros and nonfinite doubles."""
    # CoreVideo has distinct read-only and writable byte pools.
    pools = [(base, base + size) for (segment, name), (base, size) in image.sections.items()
             if name == "__objc_databytes" and segment.startswith(("__DATA", "__TEXT"))]
    names = {}
    for segment, section, start, size in tables(image, FORMATS):
        stride, expected = FORMATS[section]
        if size % stride:
            raise ValueError(f"invalid {segment},{section} size")
        for address in range(start, start + size, stride):
            raw = image.read(address, stride)
            isa, = struct.unpack_from("<Q", raw)
            row = {"section": f"{segment},{section}", "address": hex(address),
                   "isa_address": hex(isa), "raw_hex": raw.hex()}
            try:
                if isa not in names:
                    names[isa] = class_reference(cache, isa, "objc")["name"]
                if names[isa] != expected:
                    raise ValueError(f"expected {expected} at isa {isa:#x}")
                row["class_name"] = expected
                if section == "__objc_dateobj":
                    interval, = struct.unpack_from("<d", raw, 8)
                    row["time_interval"] = interval if math.isfinite(interval) else interval.hex()
                else:
                    length, pointer = struct.unpack_from("<QQ", raw, 8)
                    row.update(length=length, bytes_address=hex(pointer))
                    if length and not any(lo <= pointer and pointer + length <= hi
                                          for lo, hi in pools):
                        raise ValueError(f"invalid data range at {pointer:#x}")
                    row["bytes_hex"] = image.read(pointer, length).hex() if length else ""
                    # Writable CoreVideo payloads contain slide-chain words.
                    # Preserve both representations when extraction rebased them.
                    original = cache.read(pointer, length).hex() if length else ""
                    if original != row["bytes_hex"]:
                        row["cache_bytes_hex"] = original
            except (ValueError, OSError, OverflowError) as error:
                row["error"] = str(error)
            yield row
