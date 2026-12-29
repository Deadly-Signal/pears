#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Swift nominal-context chain tests."""

import os
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from swift_context import nominal_context  # noqa: E402


class Memory:
    def __init__(self):
        self.data = bytearray(0x400)

    def descriptor(self, address, kind, parent, text, generic=False, indirect=False):
        name_address = address + 0x100
        self.data[name_address:name_address + len(text) + 1] = text.encode() + b"\0"
        rel = parent - (address + 4) if parent else 0
        if indirect:
            rel |= 1
        struct.pack_into("<Iii", self.data, address, kind | (0x80 if generic else 0),
                         rel, name_address - (address + 8))

    def unpack(self, fmt, address):
        return struct.unpack_from(fmt, self.data, address)

    def pointer(self, address):
        return self.unpack("<Q", address)[0]

    def string(self, address):
        return self.data[address:self.data.index(0, address)].decode()


class ContextTests(unittest.TestCase):
    def test_nested_generic_and_indirect_parents(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.descriptor(0x60, 16, 0x40, "Outer", generic=True)
        cache.descriptor(0x80, 17, 0x60, "Inner")
        result = nominal_context(cache, 0x80)
        self.assertEqual(result["qualified_name"], "Module.Outer.Inner")
        self.assertTrue(result["generic_context"])
        self.assertEqual([part["generic"] for part in result["contexts"]],
                         [False, True, False])
        cache.descriptor(0x80, 17, 0xc0, "Inner", indirect=True)
        struct.pack_into("<Q", cache.data, 0xc0, 0x60)
        self.assertEqual(nominal_context(cache, 0x80), result)

    def test_unsupported_cycle_and_missing_parent(self):
        cache = Memory()
        cache.descriptor(0x40, 2, 0, "Anonymous")
        with self.assertRaisesRegex(ValueError, "unsupported"):
            nominal_context(cache, 0x40)
        cache.descriptor(0x40, 16, 0x40, "Loop")
        with self.assertRaisesRegex(ValueError, "cyclic"):
            nominal_context(cache, 0x40)
        cache.descriptor(0x40, 16, 0, "NoParent")
        with self.assertRaisesRegex(ValueError, "missing parent"):
            nominal_context(cache, 0x40)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_GROUP_IMAGE for Tahoe integration")
    def test_tahoe_groupactivities_generic_and_nested(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            generic = nominal_context(cache, 0x7ffb13969be8)
            nested = nominal_context(cache, 0x7ffb13969c44)
        self.assertEqual(generic["qualified_name"], "GroupActivities.GroupSession")
        self.assertTrue(generic["generic_context"])
        self.assertEqual(nested["qualified_name"], "GroupActivities.GroupSession.State")
        self.assertTrue(nested["generic_context"])
        self.assertEqual([part["kind"] for part in nested["contexts"]],
                         ["module", "class", "enum"])


if __name__ == "__main__":
    unittest.main()
