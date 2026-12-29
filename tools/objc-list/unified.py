#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Stream a cache-aware Objective-C inventory as JSON Lines."""

import argparse
from collections import deque
import json
import sys

from cache import CacheSet
from categories import category_record, class_reference, image_info, section_categories
from images import header_images
from inventory import inventory
from objc_sections import CLASS_LISTS, PROTOCOL_LISTS, tables
from objc_references import references
from number_literals import numbers
from collection_literals import collections_in_image
from data_literals import data_literals
from macho import MachO
from metadata import properties, protocol_record, protocol_section, protocols
from methods import decode as decode_methods
from swift_generic import generic_signature
from swift_stub import descriptor_details
from stub_list import stub_sections
from symbols import class_symbols, merge_symbols


def annotate(groups, images):
    """Attach header-info image identity to tagged lists."""
    for group in groups:
        index = group["image_index"]
        if index is not None:
            if index >= len(images):
                raise ValueError(f"header-info index out of range: {index}")
            group["image"] = images[index]
    return groups


def list_refs(groups):
    return [int(entry["address"], 16) for group in groups
            for entry in group["protocols"]]


def as_address(value):
    return int(value, 16) if value else 0


def emit_inventory(image, cache, out, class_filter=None, symbols=None):
    """Emit records and a final summary; return the number of decode errors."""
    count = {"classes": 0, "categories": 0, "protocols": 0, "errors": 0,
             "unresolved_stub_names": 0, "standalone_stubs": 0,
             "unresolved_standalone_stub_names": 0,
             "standalone_stub_contexts": {"nominal": 0, "non_nominal": 0,
                                          "unresolved": 0, "unrecognized": 0}}
    queue = deque()
    seen = set()
    images = header_images(cache)
    classes = (inventory(image)["classes"]
               if tables(image, CLASS_LISTS) else [])
    if class_filter is not None:
        classes = [item for item in classes if item["name"] == class_filter]
        if not classes:
            raise ValueError(f"class not found: {class_filter}")

    def emit(kind, value):
        out.write(json.dumps({"kind": kind, **value}, ensure_ascii=True) + "\n")

    def attempt(label, fn):
        try:
            return fn()
        except (ValueError, OSError, OverflowError) as error:
            count["errors"] += 1
            return {"error": str(error), "context": label}

    def methods(pointer):
        result = decode_methods(cache, as_address(pointer))
        annotate(result["lists"], images)
        return result

    def adoption(pointer):
        result = annotate(protocols(cache, as_address(pointer)), images)
        queue.extend(list_refs(result))
        return result

    def property_lists(pointer):
        return annotate(properties(cache, as_address(pointer)), images)

    def class_side(side, label):
        return {
            "methods": attempt(label + ".methods", lambda: methods(side["methods_address"])),
            "protocols": attempt(label + ".protocols", lambda: adoption(side["protocols_address"])),
            "properties": attempt(label + ".properties", lambda: property_lists(side["properties_address"])),
        }

    emit("header", {"schema": 9, "scope": "class" if class_filter else "image",
                    "class_filter": class_filter, "image_count": len(images)})
    for item in images:
        emit("image", item)
    superclass_cache = {}
    for cls in classes:
        label = cls["name"] or cls["address"]
        superclass = cls.get("superclass_address")
        if not superclass:
            cls["superclass_resolution"] = "root"
        elif cls.get("superclass"):
            cls["superclass_resolution"] = "image_class_list"
        else:
            # Cache results, including failures: many classes share a superclass.
            if superclass not in superclass_cache:
                def resolve_superclass():
                    result = class_reference(cache, as_address(superclass), "objc")
                    if not result.get("name"):
                        raise ValueError("class name is null")
                    return result
                superclass_cache[superclass] = attempt(
                    f"superclass.{superclass}", resolve_superclass)
            resolved = superclass_cache[superclass]
            if resolved.get("name"):
                cls["superclass"] = resolved["name"]
                cls["superclass_resolution"] = "cache_class_metadata"
            else:
                cls["superclass_resolution"] = "unresolved"
                cls["superclass_error"] = resolved.get("error", "class name is null")
        details = {"instance": class_side(cls, label),
                   "class": class_side(cls["metaclass"], label + ".metaclass")}
        emit("class", {"metadata": cls, "details": details})
        count["classes"] += 1

    # Retain section duplicates when discovering roots, then deduplicate by
    # protocol address during graph traversal.
    if class_filter is None and tables(image, PROTOCOL_LISTS):
        queue.extend(protocol_section(image))

    # Category records are also emitted independently: cached category
    # contributions may already appear in class-attached lists.
    info = image_info(image)
    emit("category_image_info", info)
    section_records = section_categories(image)
    standalone = stub_sections(image)
    if symbols is None:
        symbols = (class_symbols(image)
                   if standalone or any(kind == "swift_stub" for _, kind in section_records)
                   else {})
    for (address, kind), sections in section_records.items():
        item = attempt(f"category.{address:#x}",
                       lambda: category_record(cache, address,
                                               info["has_category_class_properties"], kind, symbols))
        if "error" in item:
            emit("error", item)
            continue
        item["sections"] = sections
        if kind == "swift_stub" and item["class"]["address"] and not item["class"]["name"]:
            count["unresolved_stub_names"] += 1
        if class_filter is not None and item["class"]["name"] != class_filter:
            continue
        # Only verified descriptor chains supply addresses; do not derive names
        # or signatures for stubs excluded by the class filter.
        swift_type = item["class"].get("swift_type")
        if kind == "swift_stub" and swift_type:
            for context in swift_type["contexts"]:
                if context["generic"]:
                    descriptor = as_address(context["address"])
                    context["generic_signature"] = attempt(
                        f"swift_generic.{context['address']}",
                        lambda descriptor=descriptor: generic_signature(cache, descriptor))
        for key in ("instance_methods", "class_methods"):
            problem = attempt("category." + key, lambda key=key: annotate(item[key]["lists"], images))
            if isinstance(problem, dict) and "error" in problem:
                emit("error", problem)
        for key in ("protocols", "instance_properties", "class_properties"):
            if item[key] is not None:
                problem = attempt("category." + key, lambda key=key: annotate(item[key], images))
                if isinstance(problem, dict) and "error" in problem:
                    emit("error", problem)
        queue.extend(list_refs(item["protocols"]))
        emit("category", {"metadata": item})
        count["categories"] += 1

    # Stub-list entries are independent of category contributions. A stub can
    # occur in both places; retain both roles rather than conflating records.
    for address, slots in standalone.items():
        item = attempt(f"stub.{address:#x}",
                       lambda: class_reference(cache, address, "swift_stub", symbols))
        if "error" in item:
            emit("error", item)
            continue
        if not item["name"]:
            count["unresolved_standalone_stub_names"] += 1
        if class_filter is not None and item["name"] != class_filter:
            continue
        item["slots"] = slots
        initializer = as_address(item.get("initializer_address"))
        item["descriptor_details"] = descriptor_details(cache, initializer)
        status = (item["descriptor_details"]["context_status"]
                  if item["descriptor_details"] else "unrecognized")
        count["standalone_stub_contexts"][status] += 1
        emit("stub", {"metadata": item})
        count["standalone_stubs"] += 1

    if class_filter is None:
        for row in data_literals(image, cache):
            count["errors"] += int("error" in row)
            emit("literal", {"metadata": row})
        for row in collections_in_image(image, cache):
            count["errors"] += int("error" in row)
            emit("collection", {"metadata": row})
        for row in numbers(image, cache):
            count["errors"] += int("error" in row)
            emit("number", {"metadata": row})
        for row in references(image, cache):
            count["errors"] += int("error" in row)
            emit("reference", {"metadata": row})

    while queue:
        address = queue.popleft()
        if address in seen:
            continue
        seen.add(address)
        record = attempt(f"protocol.{address:#x}", lambda: protocol_record(cache, address))
        if "error" in record:
            emit("error", record)
            continue
        adopted = record["adopted"]
        for label, groups in (("adopted", adopted),
                              ("instance_properties", record["instance_properties"]),
                              ("class_properties", record["class_properties"])):
            problem = attempt(f"protocol.{address:#x}.{label}",
                              lambda groups=groups: annotate(groups, images))
            if isinstance(problem, dict) and "error" in problem:
                emit("error", problem)
        for name, group in record["methods"].items():
            problem = attempt(f"protocol.{address:#x}.{name}",
                              lambda group=group: annotate(group["lists"], images))
            if isinstance(problem, dict) and "error" in problem:
                emit("error", problem)
        queue.extend(list_refs(adopted))
        emit("protocol", {"metadata": record})
        count["protocols"] += 1
    emit("summary", count)
    return count["errors"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", help="main dyld cache")
    parser.add_argument("--image", required=True, help="rebased extracted Mach-O")
    parser.add_argument("--class", dest="class_name", help="limit to one class and its protocol graph")
    parser.add_argument("--symbol-image", action="append", default=[],
                        help="additional rebased Mach-O for external class symbols (repeatable)")
    args = parser.parse_args()
    try:
        with open(args.image, "rb") as file:
            image = MachO(file.read())
        symbols = None
        if args.symbol_image:
            indices = [class_symbols(image)]
            for path in args.symbol_image:
                with open(path, "rb") as file:
                    indices.append(class_symbols(MachO(file.read())))
            symbols = merge_symbols(*indices)
        with CacheSet(args.cache) as cache:
            errors = emit_inventory(image, cache, sys.stdout, args.class_name, symbols)
        return 1 if errors else 0
    except (OSError, ValueError, OverflowError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
