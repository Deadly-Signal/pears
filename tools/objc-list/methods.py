#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Decode Objective-C method lists from a split dyld shared cache."""

import argparse
import json
import sys

from cache import CacheSet
from inventory import inventory
from images import header_images
from macho import MachO
from type_encoding import parse_method_type_encoding


def decode_method_types(raw):
    """Decode one method type encoding while preserving explicit missing data."""
    if raw is None:
        return {"raw": None, "status": "missing", "return_type": None,
                "frame_size": None, "frame_size_text": None, "arguments": [],
                "issues": [{"kind": "missing", "code": "missing_type_encoding",
                            "message": "method type encoding string is null",
                            "start": 0, "end": 0}],
                "remainder": ""}
    return parse_method_type_encoding(raw).to_dict()


def relative(base, value):
    """Resolve a signed 32-bit field-relative offset; zero represents null."""
    if not value:
        return 0
    return base + value


def list_targets(cache, pointer):
    """Resolve a direct list or tagged relative list-of-lists."""
    if not pointer:
        return []
    if not pointer & 1:
        return [(None, pointer)]
    base = pointer & ~1
    stride, count = cache.unpack("<II", base)
    if stride != 8:
        raise ValueError(f"unsupported relative-list entry size {stride}")
    cache.read(base + 8, count * 8)
    result = []
    for index in range(count):
        entry = base + 8 + index * 8
        raw, = cache.unpack("<Q", entry)
        offset = raw >> 16
        if offset & (1 << 47):
            offset -= 1 << 48
        target = entry + offset
        if not 0 <= target < (1 << 64):
            raise ValueError("relative list target overflows")
        result.append((raw & 0xffff, target))
    return result


def decode_list(cache, address, image_index=None):
    flags, count = cache.unpack("<II", address)
    stride = flags & 0xfffc
    small = bool(flags & 0x80000000)
    direct = bool(flags & 0x40000000)
    type_buffer = bool(flags & 0x20000000)
    # Dyld emits shared empty lists with flags set but no element stride.
    if stride < (12 if small else 24) and (count or stride):
        raise ValueError(f"invalid method entry size {stride} at {address:#x}")
    if not small and (direct or type_buffer):
        raise ValueError("unsupported pointer method-list flags")
    if type_buffer and not direct:
        raise ValueError("type-buffer offsets require direct selectors")
    cache.read(address + 8, count * stride)
    methods = []
    for index in range(count):
        entry = address + 8 + index * stride
        if small:
            name, typ, imp = cache.unpack("<iii", entry)
            if direct:
                name_address = cache.selector_base + (name & 0xffffffff)
            else:
                selref = relative(entry, name)
                name_address = cache.pointer(selref) if selref else 0
            type_address = (cache.selector_base + (typ & 0xffffffff)
                            if type_buffer else relative(entry + 4, typ))
            imp_address = relative(entry + 8, imp)
        else:
            name_address = cache.pointer(entry)
            type_address = cache.pointer(entry + 8)
            imp_address = cache.pointer(entry + 16)
        types = cache.string(type_address)
        methods.append({
            "selector": cache.string(name_address),
            "types": types,
            "decoded_types": decode_method_types(types),
            "implementation": hex(imp_address) if imp_address else None,
        })
    return {"address": hex(address), "image_index": image_index,
            "entry_size": stride, "flags": hex(flags), "count": count,
            "methods": methods}


def decode(cache, pointer):
    return {"pointer": hex(pointer), "lists": [
        decode_list(cache, address, image_index)
        for image_index, address in list_targets(cache, pointer)
    ]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache file")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--pointer", type=lambda value: int(value, 0),
                        help="rebased class method-list pointer")
    source.add_argument("--class", dest="class_name", help="class name in extracted image")
    parser.add_argument("--image", help="extracted rebased Mach-O (required with --class)")
    parser.add_argument("--class-methods", action="store_true",
                        help="decode the metaclass instead of instance methods")
    parser.add_argument("--resolve-images", action="store_true",
                        help="resolve list image indices to cache image paths")
    args = parser.parse_args()
    try:
        if args.class_name:
            if not args.image:
                parser.error("--class requires --image")
            with open(args.image, "rb") as file:
                classes = inventory(MachO(file.read()))["classes"]
            matches = [item for item in classes if item["name"] == args.class_name]
            if len(matches) != 1:
                raise ValueError(f"expected one matching class, got {len(matches)}")
            item = matches[0]["metaclass"] if args.class_methods else matches[0]
            pointer = int(item["methods_address"], 16) if item["methods_address"] else 0
        else:
            if args.image or args.class_methods:
                parser.error("--image and --class-methods require --class")
            pointer = args.pointer
        with CacheSet(args.cache) as cache:
            result = decode(cache, pointer)
            if args.resolve_images:
                images = header_images(cache)
                for item in result["lists"]:
                    index = item["image_index"]
                    if index is not None:
                        if index >= len(images):
                            raise ValueError(f"header-info index out of range: {index}")
                        item["image"] = images[index]
            print(json.dumps(result, indent=2, ensure_ascii=True))
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
