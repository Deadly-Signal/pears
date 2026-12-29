#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Conservative static Swift stub descriptor discovery for x86-64 caches."""

import struct
from swift_context import context_chain, nominal_context

CALL_INIT_PREFIX = b"\x55\x48\x89\xe5\x31\xc0\x89\xc7\xe8"
CALL_INIT_SUFFIX = b"\x5d\xc3"
METADATA_HEAD = b"\x55\x48\x89\xe5\x48\x83\xec\x20\x48\x89\x7d\xe8\x48\x8b\x05"
METADATA_A_MID = (b"\x31\xc9\x89\xca\x48\x83\xf8\x00\x48\x89\x45\xf0\x48\x89\x55\xf8"
                  b"\x75\x18\x48\x8b\x7d\xe8\x48\x8d\x35")
METADATA_A_TAIL = (b"\x48\x89\x45\xf0\x48\x89\x55\xf8\x48\x8b\x45\xf0\x48\x8b\x55\xf8"
                   b"\x48\x83\xc4\x20\x5d\xc3")
METADATA_B_MID = (b"\x31\xc9\x89\xca\x48\x85\xc0\x48\x89\x45\xf0\x48\x89\x55\xf8"
                  b"\x75\x1c\xeb\x00\x48\x8b\x7d\xe8\x48\x8d\x35")
METADATA_B_TAIL = (b"\x48\x89\x45\xf0\x48\x89\x55\xf8\xeb\x00\x48\x8b\x45\xf0\x48\x8b\x55\xf8"
                   b"\x48\x83\xc4\x20\x5d\xc3")


def _metadata_accessor_descriptor(cache, accessor):
    """Recognize the two observed metadata-accessor function bodies.

    The function returns class metadata (not just a type descriptor). Its slow
    path loads the class descriptor with ``lea rsi,[rip+rel32]``; only the two
    exact instruction sequences verified in the cache are accepted. Rel32
    operands for the cached-metadata slot and runtime call are not inspected.
    """
    code = cache.read(accessor, 0x4e)
    if (code[:0x0f] == METADATA_HEAD and code[0x13:0x2c] == METADATA_A_MID and
            code[0x30] == 0xe8 and code[0x35:0x4b] == METADATA_A_TAIL):
        return accessor + 0x30 + struct.unpack_from("<i", code, 0x2c)[0]
    if (code[:0x0f] == METADATA_HEAD and code[0x13:0x2d] == METADATA_B_MID and
            code[0x31] == 0xe8 and code[0x36:0x4e] == METADATA_B_TAIL):
        return accessor + 0x31 + struct.unpack_from("<i", code, 0x2d)[0]
    return None


def descriptor_details(cache, initializer):
    """Recognize verified compiler thunk shapes; never execute initializer code.

    Two initializer forms are supported: a tail jump to a simple accessor, and
    a call/return wrapper around a metadata-accessor function. Return a
    qualified source name for nominal class contexts only; other instruction
    sequences and context kinds are deliberately ignored.
    """
    if not initializer:
        return None
    try:
        code = cache.read(initializer, 12)
        if code[:8] == b"\x55\x48\x89\xe5\x31\xff\x5d\xe9":
            # push rbp; mov rbp,rsp; xor edi,edi; pop rbp; jmp rel32
            accessor = initializer + 12 + struct.unpack_from("<i", code, 8)[0]
            code = cache.read(accessor, 19)
            # lea rsi,[rip+...]; lea rdx,[rip+descriptor]; jmp rel32
            if code[:3] == b"\x48\x8d\x35" and code[7:10] == b"\x48\x8d\x15" and code[14] == 0xe9:
                descriptor = accessor + 14 + struct.unpack_from("<i", code, 10)[0]
            else:
                # Cached metadata fast path, then lea rsi,[rip+descriptor]; call.
                code = cache.read(accessor, 33)
                if (code[:3] != b"\x48\x8b\x05" or
                        code[7:20] != b"\x48\x85\xc0\x74\x03\x31\xd2\xc3\x55\x48\x89\xe5\x48" or
                        code[20:22] != b"\x8d\x35" or
                        code[26] != 0xe8 or code[31:33] != b"\x5d\xc3"):
                    return None
                descriptor = accessor + 26 + struct.unpack_from("<i", code, 22)[0]
        elif code[:9] == CALL_INIT_PREFIX:
            # push rbp; mov rbp,rsp; xor eax,eax; mov edi,eax; call rel32; pop rbp; ret
            code = cache.read(initializer, 15)
            if code[13:15] != CALL_INIT_SUFFIX:
                return None
            accessor = initializer + 13 + struct.unpack_from("<i", code, 9)[0]
            descriptor = _metadata_accessor_descriptor(cache, accessor)
            if descriptor is None:
                return None
        else:
            return None
        flags, parent_rel, name_rel, access_rel = cache.unpack("<Iiii", descriptor)
        # Only the version-zero/reserved-zero layout is supported. The class
        # descriptor's accessor must point back to the recognized thunk.
        if (flags & 0x1f != 16 or flags & 0x80 or flags & 0xff00 or
                not parent_rel or not name_rel or not access_rel):
            return None
        if descriptor + 12 + access_rel != accessor:
            return None
        result = {"descriptor_address": hex(descriptor),
                  "accessor_address": hex(accessor),
                  "source": "swift_class_descriptor_x86_64_thunk"}
        try:
            chain = context_chain(cache, descriptor)
            result["context_chain"] = chain
            result["context_status"] = "nominal" if chain["nominal"] else "non_nominal"
        except (ValueError, OSError, OverflowError, struct.error) as error:
            result["context_chain"] = None
            result["context_status"] = "unresolved"
            result["context_error"] = str(error)
        return result
    except (ValueError, OSError, OverflowError, struct.error):
        return None


def descriptor_name(cache, initializer):
    """Return only a verified nominal source name, preserving legacy API."""
    details = descriptor_details(cache, initializer)
    if not details or details["context_status"] != "nominal":
        return None
    try:
        result = nominal_context(cache, int(details["descriptor_address"], 16))
        result.update({key: details[key] for key in
                       ("descriptor_address", "accessor_address", "source")})
        return result
    except (ValueError, OSError, OverflowError, struct.error):
        return None
