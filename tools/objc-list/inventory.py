#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inventory class and ivar metadata from an extracted, rebased Mach-O."""

import argparse
import json
import sys

from macho import MachO
from ivar_layout import decode_layout


def address(value):
    return hex(value) if value else None


def class_ro(image, class_address):
    """Decode the stable class_t and class_ro_t fields for an x86-64 image."""
    isa, superclass, _, _, data = image.unpack("<QQQQQ", class_address)
    ro = data & ~7
    flags, start, size, _ = image.unpack("<IIII", ro)
    layout, name, methods, protocols, ivars, weak_layout, properties = image.unpack("<QQQQQQQ", ro + 16)
    return {
        "address": address(class_address), "isa_address": address(isa),
        "superclass_address": address(superclass), "ro_address": address(ro),
        "flags": flags, "instance_start": start, "instance_size": size,
        "name": image.string(name), "methods_address": address(methods),
        "protocols_address": address(protocols), "ivars_address": address(ivars),
        "properties_address": address(properties),
        # RO_META changes the first union member into a non-metaclass pointer.
        "ivar_layout": None if flags & 1 else decode_layout(image, layout, size),
        "non_metaclass_address": address(layout) if flags & 1 else None,
        "weak_ivar_layout": decode_layout(image, weak_layout, size),
    }, isa, superclass, ivars


def ivar_list(image, pointer):
    if not pointer:
        return []
    stride, count = image.unpack("<II", pointer)
    if stride < 32:
        raise ValueError(f"unsupported ivar stride {stride}")
    image.read(pointer + 8, count * stride)
    result = []
    for index in range(count):
        offset_ptr, name, encoding, alignment, size = image.unpack(
            "<QQQII", pointer + 8 + index * stride)
        offset = image.unpack("<I", offset_ptr)[0] if offset_ptr else None
        result.append({"name": image.string(name), "type": image.string(encoding),
                       "offset": offset, "alignment_log2": alignment, "size": size})
    return result


def inventory(image):
    key = ("__DATA_CONST", "__objc_classlist")
    if key not in image.sections:
        raise ValueError("missing __DATA_CONST,__objc_classlist")
    start, length = image.sections[key]
    if length % 8:
        raise ValueError("invalid class list size")
    pointers = image.unpack("<" + "Q" * (length // 8), start)
    classes = []
    for pointer in pointers:
        info, isa, _, ivars = class_ro(image, pointer)
        info["ivars"] = ivar_list(image, ivars)
        info["metaclass"], _, _, _ = class_ro(image, isa)
        classes.append(info)
    names = {item["address"]: item["name"] for item in classes}
    for item in classes:
        item["superclass"] = names.get(item["superclass_address"])
    return {"class_count": len(classes), "classes": classes}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", help="rebased extracted Mach-O image")
    parser.add_argument("--class", dest="name", help="return only this class")
    args = parser.parse_args()
    try:
        with open(args.image, "rb") as file:
            result = inventory(MachO(file.read()))
        if args.name:
            matches = [item for item in result["classes"] if item["name"] == args.name]
            if not matches:
                raise ValueError(f"class not found: {args.name}")
            result = matches[0]
        print(json.dumps(result, indent=2, ensure_ascii=True))
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
