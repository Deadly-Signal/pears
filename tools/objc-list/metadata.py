#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Decode cached Objective-C protocol graphs and property lists."""

import argparse
from collections import deque
import json
import sys

from cache import CacheSet
from inventory import inventory
from macho import MachO
from methods import decode as decode_methods, decode_method_types, list_targets
from property_attributes import decode_property_attributes
from type_encoding import parse_type_encoding


def hx(value):
    return hex(value) if value else None


def protocol_name(cache, address):
    if not address:
        raise ValueError("null protocol reference")
    return cache.string(cache.pointer(address + 8))


def protocols(cache, pointer):
    """Decode direct or tagged class/protocol adoption lists."""
    lists = []
    for image_index, address in list_targets(cache, pointer):
        count, = cache.unpack("<Q", address)
        cache.read(address + 8, count * 8)
        entries = []
        for index in range(count):
            target = cache.pointer(address + 8 + 8 * index)
            entries.append({"address": hx(target), "name": protocol_name(cache, target)})
        lists.append({"address": hx(address), "image_index": image_index,
                      "protocols": entries})
    return lists


def properties(cache, pointer):
    """Decode direct or tagged property lists without interpreting attributes."""
    lists = []
    for image_index, address in list_targets(cache, pointer):
        stride, count = cache.unpack("<II", address)
        # Optimized caches can share an all-zero empty property list.
        if (stride < 16 and (count or stride)) or stride % 8:
            raise ValueError(f"invalid property entry size {stride} at {address:#x}")
        cache.read(address + 8, count * stride)
        entries = []
        for index in range(count):
            entry = address + 8 + index * stride
            attributes = cache.string(cache.pointer(entry + 8))
            decoded = decode_property_attributes(attributes)
            encoding = decoded["type_encoding"]
            decoded["decoded_type"] = (parse_type_encoding(encoding).to_dict()
                                       if encoding is not None else None)
            entries.append({"name": cache.string(cache.pointer(entry)),
                            "attributes": attributes,
                            "decoded_attributes": decoded})
        lists.append({"address": hx(address), "image_index": image_index,
                      "properties": entries})
    return lists


def protocol_record(cache, address):
    """Read a protocol_t; optional trailing fields are gated by its size."""
    size, flags = cache.unpack("<II", address + 64)
    if size < 72:
        raise ValueError(f"short protocol record at {address:#x}: {size}")
    cache.read(address, size)
    ptr = lambda offset: cache.pointer(address + offset)  # noqa: E731
    method_names = ("required_instance", "required_class",
                    "optional_instance", "optional_class")
    methods = {name: decode_methods(cache, ptr(24 + index * 8))
               for index, name in enumerate(method_names)}
    extended = ptr(72) if size >= 80 else 0
    demangled = ptr(80) if size >= 88 else 0
    class_properties = ptr(88) if size >= 96 else 0
    extended_types = None
    if extended:
        # Runtime order is required instance, required class, optional instance,
        # optional class, matching the four lists above.
        total = sum(item["count"] for group in methods.values() for item in group["lists"])
        cache.read(extended, total * 8)
        extended_types = [cache.string(cache.pointer(extended + i * 8))
                          for i in range(total)]
    return {
        "address": hx(address), "name": protocol_name(cache, address),
        "size": size, "flags": flags,
        "demangled_name": cache.string(demangled),
        "adopted": protocols(cache, ptr(16)), "methods": methods,
        "instance_properties": properties(cache, ptr(56)),
        "class_properties": properties(cache, class_properties),
        "extended_method_types_address": hx(extended),
        "extended_method_types": extended_types,
        "decoded_extended_method_types": (
            [decode_method_types(item) for item in extended_types]
            if extended_types is not None else None),
    }


def protocol_graph(cache, roots):
    """Expand adoption once per address, preserving cycles as references."""
    queue = deque(roots)
    seen = set()
    result = []
    while queue:
        address = queue.popleft()
        if address in seen:
            continue
        seen.add(address)
        record = protocol_record(cache, address)
        result.append(record)
        for group in record["adopted"]:
            queue.extend(int(item["address"], 16) for item in group["protocols"])
    return result


def protocol_section(image):
    key = ("__DATA_CONST", "__objc_protolist")
    if key not in image.sections:
        raise ValueError("missing __DATA_CONST,__objc_protolist")
    start, length = image.sections[key]
    if length % 8:
        raise ValueError("invalid protocol section size")
    return image.unpack("<" + "Q" * (length // 8), start)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache")
    parser.add_argument("--image", required=True, help="rebased extracted Mach-O")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--class", dest="class_name")
    source.add_argument("--protocol", dest="protocol_name")
    args = parser.parse_args()
    try:
        with open(args.image, "rb") as file:
            image = MachO(file.read())
        with CacheSet(args.cache) as cache:
            if args.class_name:
                matches = [item for item in inventory(image)["classes"]
                           if item["name"] == args.class_name]
                if len(matches) != 1:
                    raise ValueError(f"expected one matching class, got {len(matches)}")
                item = matches[0]
                instance_adopted = protocols(cache, int(item["protocols_address"], 16)
                                             if item["protocols_address"] else 0)
                meta = item["metaclass"]
                class_adopted = protocols(cache, int(meta["protocols_address"], 16)
                                          if meta["protocols_address"] else 0)
                roots = [int(entry["address"], 16)
                         for group in instance_adopted + class_adopted
                         for entry in group["protocols"]]
                result = {
                    "class": item["name"],
                    "instance_adopted": instance_adopted,
                    "class_adopted": class_adopted,
                    "instance_properties": properties(
                        cache, int(item["properties_address"], 16)
                        if item["properties_address"] else 0),
                    "class_properties": properties(
                        cache, int(meta["properties_address"], 16)
                        if meta["properties_address"] else 0),
                    "protocol_graph": protocol_graph(cache, roots),
                }
            else:
                matches = {address for address in protocol_section(image)
                           if protocol_name(cache, address) == args.protocol_name}
                if len(matches) != 1:
                    raise ValueError(f"expected one matching protocol, got {len(matches)}")
                result = {"protocol_graph": protocol_graph(cache, matches)}
            print(json.dumps(result, indent=2, ensure_ascii=True))
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
