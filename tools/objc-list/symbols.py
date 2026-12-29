#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Read defined Objective-C class symbols from extracted 64-bit Mach-O files."""

import struct

PREFIX = "_OBJC_CLASS_$_"


def class_symbols(image):
    """Index exact class-symbol addresses; ignore imports and debug records."""
    data = image.data
    ncmds, command_bytes = struct.unpack_from("<II", data, 16)
    end = 32 + command_bytes
    offset = 32
    result = {}
    found = False
    for _ in range(ncmds):
        if offset + 8 > end:
            raise ValueError("truncated Mach-O load command")
        cmd, size = struct.unpack_from("<II", data, offset)
        if size < 8 or offset + size > end:
            raise ValueError("invalid Mach-O load command")
        if cmd == 2:
            if found or size < 24:
                raise ValueError("invalid or duplicate symbol table command")
            found = True
            _, _, symoff, count, stroff, strsize = struct.unpack_from("<IIIIII", data, offset)
            if symoff + count * 16 > len(data) or stroff + strsize > len(data):
                raise ValueError("symbol table outside Mach-O")
            for index in range(count):
                strx, kind, _, _, address = struct.unpack_from("<IBBHQ", data, symoff + index * 16)
                # N_SECT symbols are defined in a section; N_STAB and N_UNDF
                # must not be used to infer an address or target name.
                if kind & 0xe0 or kind & 0x0e != 0x0e or not strx:
                    continue
                if strx >= strsize:
                    raise ValueError("symbol string index outside table")
                start = stroff + strx
                stop = data.find(b"\0", start, stroff + strsize)
                if stop < 0:
                    raise ValueError("unterminated symbol name")
                raw = data[start:stop].decode("utf-8", errors="surrogateescape")
                if raw.startswith(PREFIX) and len(raw) > len(PREFIX):
                    result.setdefault(address, set()).add(raw)
        offset += size
    return result


def merge_symbols(*indices):
    result = {}
    for index in indices:
        for address, names in index.items():
            result.setdefault(address, set()).update(names)
    return result
