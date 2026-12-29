#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Category section and cross-subcache metadata tests."""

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
from categories import categories, category_record, image_info, section_categories  # noqa: E402
from macho import MachO  # noqa: E402
from test_objc_metadata import fixture  # noqa: E402


class FakeImage:
    def __init__(self, flags=0x40):
        self.sections = {
            ("__DATA_CONST", "__objc_imageinfo"): (0x100, 8),
            ("__DATA_CONST", "__objc_catlist"): (0x200, 8),
            ("__DATA_CONST", "__objc_nlcatlist"): (0x300, 8),
            ("__DATA_CONST", "__objc_catlist2"): (0x400, 8),
        }
        self.flags = flags

    def unpack(self, fmt, address):
        if address == 0x100:
            return (0, self.flags)
        return {0x200: (0x1800,), 0x300: (0x1800,), 0x400: (0x1880,)}[address]


def category_fixture(directory):
    path = fixture(directory)
    main = bytearray(path.read_bytes())
    sub_path = path.with_name("cache.01")
    sub = bytearray(sub_path.read_bytes())
    # Category lives in main cache; its target class and method list live in subcache.
    struct.pack_into("<QQQQQQQ", main, 0x800, 0x2c20, 0x2b00,
                     0x2a00, 0, 0x1721, 0x1701, 0x2800)
    struct.pack_into("<QQQQQQQ", main, 0x880, 0x2c20, 0x2d00,
                     0, 0, 0, 0, 0)
    struct.pack_into("<QQQQQ", sub, 0xb00, 0, 0, 0, 0, 0x2b42)
    struct.pack_into("<Q", sub, 0xb40 + 24, 0x2c00)
    sub[0xc00:0xc0b] = b"OtherClass\0"
    sub[0xc20:0xc26] = b"Extra\0"
    struct.pack_into("<QQ", sub, 0xd00, 1, 0x2a00)
    path.write_bytes(main)
    sub_path.write_bytes(sub)
    return path


class CategoriesTests(unittest.TestCase):
    def test_cross_cache_metadata_and_membership(self):
        with tempfile.TemporaryDirectory() as directory:
            with CacheSet(str(category_fixture(directory))) as cache:
                result = categories(FakeImage(), cache,
                                    {0x2d00: {"_OBJC_CLASS_$_StubName"}})
        self.assertEqual(result["category_count"], 2)
        item, stub = result["categories"]
        self.assertEqual(item["name"], "Extra")
        self.assertEqual(item["class"], {"address": "0x2b00", "name": "OtherClass",
                                         "kind": "objc"})
        self.assertEqual(item["sections"], ["__DATA_CONST,__objc_catlist",
                                             "__DATA_CONST,__objc_nlcatlist"])
        self.assertEqual(item["instance_methods"]["lists"][0]["methods"][0]["selector"],
                         "hello")
        self.assertEqual(item["protocols"][0]["protocols"][0]["name"], "Alpha")
        self.assertEqual(item["instance_properties"][0]["properties"][0]["name"], "title")
        self.assertEqual(item["class_properties"][0]["properties"][0]["name"], "title")
        self.assertEqual(stub["class"]["kind"], "swift_stub")
        self.assertEqual(stub["class"]["name"], "StubName")
        self.assertEqual(stub["class"]["name_resolution"], "objc_class_symbol")
        self.assertEqual(stub["class"]["initializer_address"], "0x2a00")

    def test_older_category_does_not_read_class_property_field(self):
        class FakeCache:
            def read(self, address, size):
                self.assert_read = (address, size)
            def pointer(self, address):
                if address >= 0x1030:
                    raise AssertionError("read absent class-property field")
                return 0
            def string(self, address):
                return None
        cache = FakeCache()
        result = category_record(cache, 0x1000, False)
        self.assertEqual(cache.assert_read, (0x1000, 48))
        self.assertIsNone(result["class_properties"])

    def test_bad_sections_and_image_info(self):
        image = FakeImage()
        image.sections[("__DATA_CONST", "__objc_catlist")] = (0x200, 9)
        with self.assertRaisesRegex(ValueError, "size"):
            section_categories(image)
        image.sections.pop(("__DATA_CONST", "__objc_imageinfo"))
        with self.assertRaisesRegex(ValueError, "imageinfo"):
            image_info(image)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_IMAGE for Tahoe integration")
    def test_tahoe_appkit_categories(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = categories(image, cache)
        self.assertEqual(result["category_count"], 68)
        self.assertTrue(result["image_info"]["dyld_categories_optimized"])
        self.assertEqual(sum("__DATA_CONST,__objc_nlcatlist" in c["sections"]
                             for c in result["categories"]), 1)
        first = result["categories"][0]
        self.assertEqual(first["class"]["name"], "NSPointerArray")
        self.assertEqual(first["instance_methods"]["lists"][0]["methods"][0]["selector"],
                         "movePointerAtIndex:toIndex:")
        cross = next(c for c in result["categories"]
                     if c["class"]["name"] == "NSDiffableDataSourceSnapshot")
        self.assertTrue(cross["class"]["address"].startswith("0x7ffc"))


if __name__ == "__main__":
    unittest.main()
