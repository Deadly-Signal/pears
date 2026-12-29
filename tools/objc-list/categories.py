#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Decode static Objective-C category records in a dyld shared cache."""

import argparse
import json
import sys

from cache import CacheSet
from macho import MachO
from metadata import hx, properties, protocols
from methods import decode as decode_methods


def image_info(image):
    """Find the image-wide flag that determines category record layout."""
    matches = [(address, size) for (segment, name), (address, size) in image.sections.items()
               if segment.startswith("__DATA") and name == "__objc_imageinfo"]
    if len(matches) != 1 or matches[0][1] < 8:
        raise ValueError("expected one valid __objc_imageinfo section")
    version, flags = image.unpack("<II", matches[0][0])
    if version != 0:
        raise ValueError(f"unsupported Objective-C image info version {version}")
    return {"version": version, "flags": flags,
            "has_category_class_properties": bool(flags & 0x40),
            "dyld_categories_optimized": bool(flags & 1)}


def section_categories(image):
    """Keep section membership, including non-lazy and Swift-stub lists."""
    kinds = {"__objc_catlist": "objc", "__objc_nlcatlist": "objc",
             "__objc_catlist2": "swift_stub"}
    records = {}
    for (segment, section), (start, size) in image.sections.items():
        if not segment.startswith("__DATA") or section not in kinds:
            continue
        if size % 8:
            raise ValueError(f"invalid {segment},{section} size")
        entries = image.unpack("<" + "Q" * (size // 8), start)
        for address in entries:
            if not address:
                raise ValueError(f"null category pointer in {section}")
            key = (address, kinds[section])
            records.setdefault(key, []).append(f"{segment},{section}")
    return records


def class_reference(cache, address, kind):
    if not address:
        return {"address": None, "name": None, "kind": kind}
    if kind == "swift_stub":
        # catlist2 uses Swift stub classes, not the Objective-C class_t layout.
        return {"address": hx(address), "name": None, "kind": kind}
    data = cache.pointer(address + 32)
    # x86-64 FAST_DATA_MASK64, including the Swift flag bits.
    ro = data & 0x00007ffffffffff8
    if not ro:
        raise ValueError(f"null class data at {address:#x}")
    return {"address": hx(address), "name": cache.string(cache.pointer(ro + 24)),
            "kind": kind}


def category_record(cache, address, class_properties, kind="objc"):
    """Decode one category_t; class-property field presence is image-wide."""
    if kind not in ("objc", "swift_stub"):
        raise ValueError(f"unknown category target kind {kind}")
    # Old images have only the first six pointers. Never read an absent field.
    cache.read(address, 56 if class_properties else 48)
    name, cls, instance, class_methods, adopted, instance_properties = (
        cache.pointer(address + i * 8) for i in range(6))
    meta_properties = cache.pointer(address + 48) if class_properties else 0
    return {
        "address": hx(address), "name": cache.string(name),
        "class": class_reference(cache, cls, kind),
        "instance_methods": decode_methods(cache, instance),
        "class_methods": decode_methods(cache, class_methods),
        "protocols": protocols(cache, adopted),
        "instance_properties": properties(cache, instance_properties),
        "class_properties": properties(cache, meta_properties) if class_properties else None,
    }


def categories(image, cache):
    info = image_info(image)
    records = section_categories(image)
    result = []
    for (address, kind), sections in records.items():
        record = category_record(cache, address, info["has_category_class_properties"], kind)
        record["sections"] = sections
        result.append(record)
    return {"image_info": info, "category_count": len(result), "categories": result}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache")
    parser.add_argument("--image", required=True, help="rebased extracted Mach-O")
    parser.add_argument("--class", dest="class_name", help="filter by target class name")
    args = parser.parse_args()
    try:
        with open(args.image, "rb") as file:
            image = MachO(file.read())
        with CacheSet(args.cache) as cache:
            result = categories(image, cache)
        if args.class_name:
            result["categories"] = [item for item in result["categories"]
                                    if item["class"]["name"] == args.class_name]
            result["category_count"] = len(result["categories"])
        print(json.dumps(result, indent=2, ensure_ascii=True))
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
