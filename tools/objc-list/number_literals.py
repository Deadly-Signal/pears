# SPDX-License-Identifier: MIT
"""Static x86-64 NSConstant number objects in rebased images."""

import math
import struct
from functools import lru_cache

from categories import class_reference
from objc_sections import tables


# Foundation's float instance is 12 bytes with 8-byte section alignment.
FORMATS = {"__objc_intobj": (24, "NSConstantIntegerNumber", "q"),
           "__objc_floatobj": (16, "NSConstantFloatNumber", "f"),
           "__objc_doubleobj": (16, "NSConstantDoubleNumber", "d")}


def numbers(image, cache):
    """Keep raw storage, including NaN payloads and unsigned integer bits."""
    @lru_cache(maxsize=64)
    def class_name(isa):
        return class_reference(cache, isa, "objc")["name"]

    for segment, section, start, size in tables(image, FORMATS):
        stride, expected, code = FORMATS[section]
        if size % stride:
            raise ValueError(f"invalid {segment},{section} size")
        for address in range(start, start + size, stride):
            data = image.read(address, stride)
            isa, = struct.unpack_from("<Q", data)
            row = {"section": f"{segment},{section}", "address": hex(address),
                   "isa_address": hex(isa), "raw_hex": data.hex()}
            try:
                if not isa or class_name(isa) != expected:
                    raise ValueError(f"expected {expected} at isa {isa:#x}")
                row["class_name"] = expected
                if code == "q":
                    encoding, = struct.unpack_from("<Q", data, 8)
                    row["encoding_address"] = hex(encoding)
                    row["encoding"] = cache.string(encoding) if encoding else None
                    # The ivar is signed 64-bit storage regardless of boxing type.
                    row["signed_storage"], = struct.unpack_from("<q", data, 16)
                else:
                    value, = struct.unpack_from("<" + code, data, 8)
                    row["value"] = value if math.isfinite(value) else value.hex()
            except (OSError, ValueError, OverflowError) as error:
                row["error"] = str(error)
            yield row
