#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Protocol/property fixtures, including cyclic graphs and subcache lists."""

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
from inventory import inventory  # noqa: E402
from macho import MachO  # noqa: E402
from metadata import properties, protocol_graph, protocols  # noqa: E402
from test_objc_methods import split_cache  # noqa: E402


def fixture(directory):
    path = split_cache(directory)
    main = bytearray(path.read_bytes())
    sub_path = path.with_name("cache.01")
    sub = bytearray(sub_path.read_bytes())
    # Two tagged list-of-lists, in the main file, target the subcache.
    for off, target, image in ((0x700, 0x2800, 3), (0x720, 0x2480, 4)):
        struct.pack_into("<II", main, off, 8, 1)
        entry = 0x1000 + off + 8
        struct.pack_into("<Q", main, off + 8, ((target - entry) << 16) | image)
    # A list of properties, and an adoption list for protocol Alpha.
    struct.pack_into("<IIQQ", sub, 0x800, 16, 1, 0x2900, 0x2910)
    struct.pack_into("<QQ", sub, 0x480, 1, 0x2500)
    sub[0x900:0x906] = b"title\0"
    sub[0x910:0x918] = b'T@,N,R\0\0'
    sub[0x920:0x926] = b"Alpha\0"
    sub[0x930:0x935] = b"Beta\0"
    sub[0x940:0x94c] = b"v24@0:8@?16\0"
    # Alpha adopts Beta, and Beta adopts Alpha. Records use 96-byte layout.
    for off, name, adoption in ((0x500, 0x2920, 0x2700),
                                 (0x580, 0x2930, 0x2720)):
        struct.pack_into("<QQQQQQQQIIQQQ", sub, off, 0, name, adoption,
                         0, 0, 0, 0, 0x2800, 96, 0, 0, 0, 0)
    struct.pack_into("<QQ", sub, 0x700, 1, 0x2580)
    struct.pack_into("<QQ", sub, 0x720, 1, 0x2500)
    # Alpha has one required method and one extended method type.
    struct.pack_into("<Q", sub, 0x500 + 24, 0x2a00)
    struct.pack_into("<Q", sub, 0x500 + 72, 0x2a30)
    struct.pack_into("<II", sub, 0xa00, 0xc000000c, 1)
    struct.pack_into("<Iii", sub, 0xa08, 0, 0x1310 - 0x2a0c, 0)
    struct.pack_into("<Q", sub, 0xa30, 0x2940)
    path.write_bytes(main)
    sub_path.write_bytes(sub)
    return path


class MetadataTests(unittest.TestCase):
    def test_tagged_subcache_lists_and_cyclic_protocols(self):
        with tempfile.TemporaryDirectory() as directory:
            with CacheSet(str(fixture(directory))) as cache:
                props = properties(cache, 0x1701)
                refs = protocols(cache, 0x1721)
                graph = protocol_graph(cache, [0x2500])
        self.assertEqual(props[0]["image_index"], 3)
        prop = props[0]["properties"][0]
        self.assertEqual({key: prop[key] for key in ("name", "attributes")},
                         {"name": "title", "attributes": "T@,N,R"})
        self.assertEqual(prop["decoded_attributes"]["status"], "ok")
        self.assertEqual(prop["decoded_attributes"]["type_encoding"], "@")
        self.assertEqual(prop["decoded_attributes"]["decoded_type"]["status"], "ok")
        self.assertEqual(prop["decoded_attributes"]["decoded_type"]["type"]["kind"], "object")
        self.assertTrue(prop["decoded_attributes"]["nonatomic"])
        self.assertTrue(prop["decoded_attributes"]["readonly"])
        self.assertEqual(refs[0]["image_index"], 4)
        self.assertEqual(refs[0]["protocols"][0]["name"], "Alpha")
        self.assertEqual([p["name"] for p in graph], ["Alpha", "Beta"])
        self.assertEqual(graph[1]["adopted"][0]["protocols"][0]["name"], "Alpha")
        self.assertEqual(graph[0]["instance_properties"][0]["properties"][0]["name"], "title")
        self.assertEqual(graph[0]["extended_method_types"], ["v24@0:8@?16"])
        self.assertEqual(graph[0]["decoded_extended_method_types"][0]["status"], "ok")
        self.assertEqual(graph[0]["decoded_extended_method_types"][0]["return_type"]
                         ["symbol"], "v")
        self.assertEqual(graph[0]["decoded_extended_method_types"][0]["frame_size"], 24)
        self.assertEqual(graph[0]["methods"]["required_instance"]["lists"][0]
                         ["methods"][0]["selector"], "hello")

    def test_short_valid_record_has_no_optional_fields(self):
        with tempfile.TemporaryDirectory() as directory:
            path = fixture(directory)
            sub = path.with_name("cache.01")
            data = bytearray(sub.read_bytes())
            struct.pack_into("<I", data, 0x500 + 64, 72)
            sub.write_bytes(data)
            with CacheSet(str(path)) as cache:
                result = protocol_graph(cache, [0x2500])[0]
        self.assertIsNone(result["extended_method_types"])
        self.assertIsNone(result["decoded_extended_method_types"])
        self.assertEqual(result["class_properties"], [])

    def test_bad_property_stride_and_short_protocol(self):
        with tempfile.TemporaryDirectory() as directory:
            path = fixture(directory)
            sub_path = path.with_name("cache.01")
            data = bytearray(sub_path.read_bytes())
            struct.pack_into("<I", data, 0x800, 8)
            struct.pack_into("<I", data, 0x500 + 64, 64)
            sub_path.write_bytes(data)
            with CacheSet(str(path)) as cache:
                with self.assertRaisesRegex(ValueError, "property entry size"):
                    properties(cache, 0x1701)
                with self.assertRaisesRegex(ValueError, "short protocol"):
                    protocol_graph(cache, [0x2500])

    def test_null_lists(self):
        self.assertEqual(properties(None, 0), [])
        self.assertEqual(protocols(None, 0), [])

    def test_shared_empty_property_list(self):
        class Fake:
            def unpack(self, fmt, address):
                return (0, 0)
            def read(self, address, size):
                return b""
        self.assertEqual(properties(Fake(), 0x1000)[0]["properties"], [])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_IMAGE for Tahoe integration")
    def test_tahoe_class_protocols_and_properties(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        app = next(c for c in inventory(image)["classes"] if c["name"] == "NSApplication")
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            adopted = protocols(cache, int(app["protocols_address"], 16))
            props = properties(cache, int(app["properties_address"], 16))
            graph = protocol_graph(cache, [int(p["address"], 16)
                                   for group in adopted for p in group["protocols"]])
        self.assertEqual([len(group["protocols"]) for group in adopted], [1, 10])
        self.assertEqual([len(group["properties"]) for group in props], [6, 1, 1, 1, 2, 189])
        self.assertEqual(props[0]["image_index"], 812)
        self.assertEqual(len(graph), 13)
        self.assertIn("NSObject", [p["name"] for p in graph])


if __name__ == "__main__":
    unittest.main()
