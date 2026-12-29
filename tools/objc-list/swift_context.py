#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Read supported Swift nominal context chains without executing metadata."""


def nominal_context(cache, address):
    """Return module-qualified nominal components, not instantiated types.

    Named module, class, struct and enum contexts are supported; anonymous and
    extension contexts are deliberately rejected rather than misidentified.
    """
    kinds = {0: "module", 16: "class", 17: "struct", 18: "enum"}
    seen = set()
    parts = []
    while address:
        if address in seen:
            raise ValueError("cyclic Swift context parent")
        seen.add(address)
        flags, parent_rel, name_rel = cache.unpack("<Iii", address)
        kind = flags & 0x1f
        if kind not in kinds or flags & 0xff00:
            raise ValueError("unsupported Swift context kind or flags")
        if not name_rel:
            raise ValueError("missing Swift context name")
        name = cache.string(address + 8 + name_rel)
        if not name:
            raise ValueError("empty Swift context name")
        parts.append({"address": hex(address), "kind": kinds[kind], "name": name,
                      "generic": bool(flags & 0x80)})
        if kind == 0:
            if parent_rel or flags & 0x80:
                raise ValueError("invalid Swift module context")
            parts.reverse()
            return {"qualified_name": ".".join(part["name"] for part in parts),
                    "generic_context": any(part["generic"] for part in parts),
                    "contexts": parts}
        if not parent_rel:
            raise ValueError("Swift type missing parent")
        slot = address + 4
        address = slot + (parent_rel & ~1)
        if parent_rel & 1:
            address = cache.pointer(address)
            if not address:
                raise ValueError("null indirect Swift context parent")
    raise ValueError("missing Swift context")
