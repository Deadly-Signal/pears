# SPDX-License-Identifier: MIT
"""Resolve static references from rebased Objective-C data sections."""

from categories import class_reference
from metadata import protocol_name
from objc_sections import slots, tables


KINDS = {"__objc_selrefs": "selector", "__objc_classrefs": "class",
         "__objc_superrefs": "super", "__objc_protorefs": "protocol"}


def references(image, cache):
    """Keep slot identity even when a weak target is null or unreadable."""
    if not tables(image, KINDS):
        return
    for target, slot in slots(image, KINDS, allow_null=True):
        kind = KINDS[slot["section"].split(",")[-1]]
        row = {**slot, "reference_kind": kind, "address": hex(target) if target else None,
               "name": None}
        if target:
            try:
                if kind == "selector":
                    row["name"] = cache.string(target)
                elif kind == "protocol":
                    row["name"] = protocol_name(cache, target)
                else:
                    # A super reference points at a class or metaclass. Do
                    # not follow its superclass pointer or simulate dispatch.
                    row["name"] = class_reference(cache, target, "objc")["name"]
            except (ValueError, OSError, OverflowError) as error:
                row["error"] = str(error)
        yield row
