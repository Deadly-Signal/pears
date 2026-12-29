#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Enumerate static Swift class stub-list entries in an extracted Mach-O."""


def stub_sections(image):
    """Return unique stub addresses and every section/slot that references them."""
    result = {}
    for (segment, name), (start, size) in image.sections.items():
        if not segment.startswith("__DATA") or name != "__objc_stublist":
            continue
        if size % 8:
            raise ValueError(f"invalid {segment},{name} size")
        for index in range(size // 8):
            slot = start + index * 8
            address, = image.unpack("<Q", slot)
            if not address:
                raise ValueError(f"null stub-list pointer at {slot:#x}")
            result.setdefault(address, []).append(
                {"section": f"{segment},{name}", "slot_address": hex(slot)})
    return result
