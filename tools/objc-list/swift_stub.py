#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Conservative static Swift stub descriptor discovery for x86-64 caches."""

import struct


def descriptor_name(cache, initializer):
    """Recognize two compiler accessor shapes; never execute initializer code.

    Return a qualified source name, not a reconstructed Objective-C runtime
    name. Other instruction sequences and context kinds are deliberately ignored.
    """
    if not initializer:
        return None
    try:
        code = cache.read(initializer, 12)
        # push rbp; mov rbp,rsp; xor edi,edi; pop rbp; jmp rel32
        if code[:8] != b"\x55\x48\x89\xe5\x31\xff\x5d\xe9":
            return None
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
        flags, parent_rel, name_rel, access_rel = cache.unpack("<Iiii", descriptor)
        # Only the version-zero/reserved-zero layout is supported. The class
        # descriptor's accessor must point back to the recognized thunk.
        if (flags & 0x1f != 16 or flags & 0x80 or flags & 0xff00 or
                not parent_rel or not name_rel or not access_rel):
            return None
        if descriptor + 12 + access_rel != accessor:
            return None
        parent_slot = descriptor + 4
        parent = parent_slot + (parent_rel & ~1)
        if parent_rel & 1:
            parent = cache.pointer(parent)
        module_flags, module_parent, module_name = cache.unpack("<Iii", parent)
        if module_flags & 0x1f or module_flags & 0xff00 or module_parent or not module_name:
            return None
        module = cache.string(parent + 8 + module_name)
        name = cache.string(descriptor + 8 + name_rel)
        if not module or not name:
            return None
        return {"qualified_name": module + "." + name,
                "descriptor_address": hex(descriptor),
                "accessor_address": hex(accessor),
                "source": "swift_class_descriptor_x86_64_thunk"}
    except (ValueError, OSError, OverflowError, struct.error):
        return None
