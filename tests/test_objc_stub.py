#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Swift-stub symbol resolution tests, including ambiguity and malformed input."""

import os
import pathlib
import struct
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
sys.path.insert(0, str(ROOT / "tests"))
from cache import CacheSet  # noqa: E402
from categories import categories, class_reference  # noqa: E402
from macho import MachO  # noqa: E402
from symbols import class_symbols, merge_symbols  # noqa: E402
from test_objc_categories import category_fixture  # noqa: E402


def symbol_image():
    data = bytearray(0x300)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 1, 24)
    struct.pack_into("<IIIIII", data, 32, 2, 24, 0x80, 4, 0x100, 0x100)
    names = (b"\0_OBJC_CLASS_$_StubName\0"
             b"_OBJC_CLASS_$_Other\0"
             b"_OBJC_CLASS_$_Ignored\0")
    data[0x100:0x100 + len(names)] = names
    first = 1
    second = names.index(b"_OBJC_CLASS_$_Other")
    third = names.index(b"_OBJC_CLASS_$_Ignored")
    struct.pack_into("<IBBHQ", data, 0x80, first, 0x1e, 1, 0, 0x2d00)
    struct.pack_into("<IBBHQ", data, 0x90, second, 0x0f, 1, 0, 0x2d10)
    struct.pack_into("<IBBHQ", data, 0xa0, third, 0x01, 0, 0, 0x2d20)  # undefined
    struct.pack_into("<IBBHQ", data, 0xb0, third, 0xee, 1, 0, 0x2d30)  # STAB
    return data


class StubTests(unittest.TestCase):
    def test_defined_symbols_only_and_merge(self):
        index = class_symbols(MachO(symbol_image()))
        self.assertEqual(index, {0x2d00: {"_OBJC_CLASS_$_StubName"},
                                 0x2d10: {"_OBJC_CLASS_$_Other"}})
        combined = merge_symbols(index, {0x2d00: {"_OBJC_CLASS_$_Alias"}})
        self.assertEqual(len(combined[0x2d00]), 2)

    def test_missing_conflicting_and_invalid_stub_marker(self):
        with tempfile.TemporaryDirectory() as directory:
            with CacheSet(str(category_fixture(directory))) as cache:
                unknown = class_reference(cache, 0x2d00, "swift_stub", {})
                ambiguous = class_reference(cache, 0x2d00, "swift_stub", {
                    0x2d00: {"_OBJC_CLASS_$_A", "_OBJC_CLASS_$_B"}})
                invalid = class_reference(cache, 0x2b00, "swift_stub", {})
        self.assertIsNone(unknown["name"])
        self.assertEqual(unknown["name_resolution"], "no_matching_objc_class_symbol")
        self.assertIsNone(ambiguous["name"])
        self.assertEqual(ambiguous["name_resolution"], "ambiguous_symbols")
        self.assertEqual(invalid["name_resolution"], "not_a_stub_marker")

    def test_bad_symbol_table_rejected(self):
        data = symbol_image()
        struct.pack_into("<I", data, 0x80, 0x100)
        with self.assertRaisesRegex(ValueError, "string index"):
            class_symbols(MachO(data))
        data = symbol_image()
        struct.pack_into("<I", data, 32 + 8, 0x2f0)
        with self.assertRaisesRegex(ValueError, "outside"):
            class_symbols(MachO(data))

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_STUB_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_STUB_IMAGE for Tahoe integration")
    def test_tahoe_extensionkit_stub(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_STUB_IMAGE"]).read_bytes())
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = categories(image, cache)
        stub = next(item["class"] for item in result["categories"]
                    if item["class"]["kind"] == "swift_stub")
        self.assertEqual(stub["name"], "_TtC12ExtensionKit32_EXRunningUIViewServiceExtension")
        self.assertEqual(stub["name_resolution"], "objc_class_symbol")
        self.assertEqual(stub["address"], "0x7ffb43b37a60")
        self.assertEqual(stub["initializer_address"], "0x7ffb1315d2c0")


if __name__ == "__main__":
    unittest.main()
