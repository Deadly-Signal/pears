#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Map Objective-C header-info indices to dyld cache image paths."""

import argparse
from functools import lru_cache
import json
import os
import struct
import sys

from cache import CacheSet


def image_paths(cache):
    """Index the cache image-text table by unslid Mach-O header address."""
    offset, count = struct.unpack_from("<QQ", cache.header, 0x88)
    table = cache._read_file(cache.main, offset, count * 32)
    file_size = os.fstat(cache.main.fileno()).st_size

    @lru_cache(maxsize=256)
    def page(index):
        pos = index * 4096
        if pos >= file_size:
            raise ValueError("image path outside cache file")
        return cache._read_file(cache.main, pos, min(4096, file_size - pos))

    def path_string(offset):
        parts = []
        # File paths are variable length; stop at EOF or a terminating NUL.
        while offset < file_size:
            block = page(offset // 4096)
            fragment = block[offset % 4096:]
            nul = fragment.find(b"\0")
            if nul >= 0:
                return (b"".join(parts) + fragment[:nul]).decode(
                    "utf-8", errors="surrogateescape")
            parts.append(fragment)
            offset += len(fragment)
        raise ValueError("unterminated image path")

    paths = {}
    for index in range(count):
        _, address, _, path_offset = struct.unpack_from("<16sQII", table, index * 32)
        name = path_string(path_offset)
        paths.setdefault(address, []).append(name)
    return paths


def header_images(cache):
    """Decode header-info-ro records; join by Mach-O address, never by index."""
    if cache.header_info_ro is None:
        raise ValueError("cache has no Objective-C header-info-ro table")
    base = cache.header_info_ro
    count, stride = cache.unpack("<II", base)
    if stride < 16 or stride % 8:
        raise ValueError(f"unsupported Objective-C header-info stride {stride}")
    data = cache.read(base + 8, count * stride)
    paths = image_paths(cache)
    result = []
    for index in range(count):
        entry = base + 8 + index * stride
        mhdr_offset, info_offset = struct.unpack_from("<qq", data, index * stride)
        mhdr = entry + mhdr_offset
        info = entry + 8 + info_offset
        if not 0 <= mhdr < 1 << 64 or not 0 <= info < 1 << 64:
            raise ValueError(f"header-info offset overflows at index {index}")
        result.append({"index": index, "header_address": hex(mhdr),
                       "image_info_address": hex(info), "paths": paths.get(mhdr, [])})
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache file")
    parser.add_argument("--index", type=int, help="show one Objective-C header-info index")
    args = parser.parse_args()
    try:
        with CacheSet(args.cache) as cache:
            result = header_images(cache)
        if args.index is not None:
            if args.index < 0 or args.index >= len(result):
                raise ValueError(f"header-info index out of range: {args.index}")
            result = result[args.index]
        print(json.dumps(result, indent=2, ensure_ascii=True))
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
