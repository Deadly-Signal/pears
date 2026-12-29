# SPDX-License-Identifier: MIT
"""Static pointer tables in rebased x86-64 Objective-C images."""

CLASS_LISTS = ("__objc_classlist", "__objc_nlclslist")
PROTOCOL_LISTS = ("__objc_protolist",)


def tables(image, names):
    return [(segment, name, start, size)
            for (segment, name), (start, size) in image.sections.items()
            if segment.startswith("__DATA") and name in names]


def slots(image, names, *, allow_null=False):
    """Preserve duplicate references and validate each table before traversal."""
    sections = tables(image, names)
    if not sections:
        raise ValueError(f"missing {names[0]}")
    for segment, name, start, size in sections:
        if size % 8:
            raise ValueError(f"invalid {segment},{name} size")
        for slot in range(start, start + size, 8):
            target, = image.unpack("<Q", slot)
            if not target and not allow_null:
                raise ValueError(f"null {name} pointer at {slot:#x}")
            yield target, {"section": f"{segment},{name}", "slot_address": hex(slot)}
