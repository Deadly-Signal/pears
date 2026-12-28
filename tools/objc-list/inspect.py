#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inspect tagged Objective-C relative list-of-lists in a dyld cache file.

This deliberately reports list addresses, not methods or runtime loaded state.
Pass the cache file containing the list and the rebased, tagged pointer.
"""

import argparse
import json
import struct
import sys


def read_exact(file, offset, size):
    file.seek(offset)
    data = file.read(size)
    if len(data) != size:
        raise ValueError("truncated cache")
    return data


def inspect(file, pointer):
    """Decode a list-of-lists using this file's dyld VM mappings."""
    if not pointer & 1:
        raise ValueError("pointer is not tagged as a relative list-of-lists")
    file.seek(0, 2)
    file_size = file.tell()
    header = read_exact(file, 0, 24)
    if not header[:16].startswith(b"dyld_v1"):
        raise ValueError("not a dyld cache")
    offset, count = struct.unpack_from("<II", header, 16)
    if offset > file_size or count > (file_size - offset) // 32:
        raise ValueError("invalid mapping table")
    mappings = []
    table = read_exact(file, offset, count * 32)
    for i in range(count):
        address, size, file_offset, _, _ = struct.unpack_from("<QQQII", table, i * 32)
        if file_offset > file_size or size > file_size - file_offset:
            raise ValueError("mapping exceeds cache file")
        mappings.append((address, size, file_offset))

    def read_vm(address, size):
        for start, length, file_offset in mappings:
            if start <= address and address - start <= length and size <= length - (address - start):
                return read_exact(file, file_offset + address - start, size)
        raise ValueError(f"address range at {address:#x} is not mapped in this cache file")

    address = pointer & ~1
    entry_size, count = struct.unpack("<II", read_vm(address, 8))
    if entry_size != 8:
        raise ValueError(f"unsupported list entry size {entry_size}")
    # Verify the entire range is mapped before allocating or iterating.
    entries = read_vm(address + 8, count * entry_size)
    result = []
    for i in range(count):
        raw, = struct.unpack_from("<Q", entries, i * entry_size)
        relative = raw >> 16
        if relative & (1 << 47):
            relative -= 1 << 48
        entry_address = address + 8 + i * entry_size
        target = entry_address + relative
        if not 0 <= target < 1 << 64:
            raise ValueError("relative list address overflows")
        result.append({"image_index": raw & 0xffff,
                       "entry_address": hex(entry_address),
                       "list_address": hex(target)})
    return {"list_address": hex(address), "entry_size": entry_size, "entries": result}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="cache file containing the list")
    parser.add_argument("pointer", type=lambda value: int(value, 0),
                        help="rebased tagged pointer, e.g. 0x...")
    args = parser.parse_args()
    try:
        with open(args.cache, "rb") as file:
            print(json.dumps(inspect(file, args.pointer), indent=2))
    except (OSError, ValueError, struct.error) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
