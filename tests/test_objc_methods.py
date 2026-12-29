#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Synthetic split-cache and method encoding tests, without Apple binaries."""

import pathlib
import os
import struct
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from methods import decode, decode_list, decode_method_types, list_targets  # noqa: E402
from inventory import inventory  # noqa: E402
from macho import MachO  # noqa: E402


def split_cache(directory):
    main = bytearray(0x1000)
    sub = bytearray(0x1000)
    for data, vm in ((main, 0x1000), (sub, 0x2000)):
        data[:16] = b"dyld_v1  x86_64\0"
        struct.pack_into("<II", data, 0x10, 0x400, 1)
        struct.pack_into("<QQQII", data, 0x400, vm, 0x1000, 0, 5, 5)
    uuid = bytes(range(16))
    sub[0x58:0x68] = uuid
    struct.pack_into("<Q", main, 0xe0, 0x1000)
    struct.pack_into("<II", main, 0x188, 0x440, 1)
    main[0x440:0x450] = uuid
    main[0x458:0x45c] = b".01\0"
    struct.pack_into("<QQ", main, 0x1d0, 0x480, 72)
    struct.pack_into("<II", main, 0x480, 2, 0)
    struct.pack_into("<Q", main, 0x480 + 48, 0x300)
    main[0x300:0x306] = b"hello\0"
    main[0x310:0x319] = b"v16@0:8\0\0"
    # A tagged list-of-lists in the main cache points into the subcache.
    struct.pack_into("<II", main, 0x280, 8, 1)
    struct.pack_into("<Q", main, 0x288, ((0x2200 - 0x1288) << 16) | 9)
    struct.pack_into("<II", sub, 0x200, 0xc000000f, 1)
    struct.pack_into("<Iii", sub, 0x208, 0, 0x1310 - 0x220c, 0x2250 - 0x2210)
    # A v2 rebase chain containing one pointer at 0x1600.
    struct.pack_into("<II", main, 0x138, 0x4d0, 1)
    struct.pack_into("<QQQQQQII", main, 0x4d0, 0x1000, 0x1000, 0,
                     0x520, 42, 0, 3, 3)
    struct.pack_into("<IIIIIIQQH", main, 0x520, 2, 0x1000, 40, 1, 42, 0,
                     0x00ffff0000000000, 0x1000, 0x180)
    struct.pack_into("<Q", main, 0x600, 0x310)
    path = pathlib.Path(directory) / "cache"
    path.write_bytes(main)
    path.with_name("cache.01").write_bytes(sub)
    return path


class MethodTests(unittest.TestCase):
    def test_missing_method_encoding_is_explicit(self):
        result = decode_method_types(None)
        self.assertIsNone(result["raw"])
        self.assertEqual(result["status"], "missing")
        self.assertEqual(result["issues"][0]["code"], "missing_type_encoding")

    def test_split_cache_tagged_direct_and_slide_v2(self):
        with tempfile.TemporaryDirectory() as directory:
            path = split_cache(directory)
            with CacheSet(str(path)) as cache:
                self.assertEqual(cache.pointer(0x1600), 0x1310)
                result = decode(cache, 0x1281)
                self.assertEqual(len(result["lists"]), 1)
                result = result["lists"][0]
                self.assertEqual(result["image_index"], 9)
                method = result["methods"][0]
                self.assertEqual(
                    {key: method[key] for key in ("selector", "types", "implementation")},
                    {"selector": "hello", "types": "v16@0:8",
                     "implementation": "0x2250"})
                self.assertEqual(method["decoded_types"]["status"], "ok")
                self.assertEqual(method["decoded_types"]["return_type"]["symbol"], "v")
                self.assertEqual(method["decoded_types"]["frame_size"], 16)
                self.assertEqual([arg["offset"] for arg in method["decoded_types"]["arguments"]],
                                 [0, 8])

    def test_uuid_mismatch_fails(self):
        with tempfile.TemporaryDirectory() as directory:
            path = split_cache(directory)
            sub = path.with_name("cache.01")
            data = bytearray(sub.read_bytes())
            data[0x58] ^= 1
            sub.write_bytes(data)
            with self.assertRaisesRegex(ValueError, "UUID mismatch"):
                CacheSet(str(path))

    def test_bad_method_stride(self):
        class Fake:
            def unpack(self, fmt, address):
                return (0x80000004, 1)
        with self.assertRaisesRegex(ValueError, "entry size"):
            decode_list(Fake(), 0x1000)

    def test_empty_shared_method_list(self):
        class Fake:
            def unpack(self, fmt, address):
                return (3, 0)
            def read(self, address, size):
                self.assert_size = size
                return b""
        cache = Fake()
        result = decode_list(cache, 0x1000)
        self.assertEqual(result["methods"], [])
        self.assertEqual(cache.assert_size, 0)

    def test_indirect_and_pointer_methods(self):
        class Fake:
            selector_base = 0x1000
            def unpack(self, fmt, address):
                if address == 0x2000:
                    return (0x8000000c, 1)
                if address == 0x2008:
                    return (0x18, 0x24, 0x30)
                if address == 0x3000:
                    return (24, 1)
                raise AssertionError((fmt, address))
            def read(self, address, size):
                return b"\0" * size
            def pointer(self, address):
                return {0x2020: 0x4000, 0x3008: 0x4000,
                        0x3010: 0x5000, 0x3018: 0x6000}[address]
            def string(self, address):
                return {0x4000: "selector", 0x2030: "encoding",
                        0x5000: "encoding"}[address]
        cache = Fake()
        indirect = decode_list(cache, 0x2000)["methods"][0]
        self.assertEqual(
            {key: indirect[key] for key in ("selector", "types", "implementation")},
            {"selector": "selector", "types": "encoding",
             "implementation": "0x2040"})
        self.assertEqual(indirect["decoded_types"]["raw"], "encoding")
        self.assertNotEqual(indirect["decoded_types"]["status"], "ok")
        pointer = decode_list(cache, 0x3000)["methods"][0]
        self.assertEqual(
            {key: pointer[key] for key in ("selector", "types", "implementation")},
            {"selector": "selector", "types": "encoding",
             "implementation": "0x6000"})

    def test_direct_type_buffer(self):
        class Fake:
            selector_base = 0x1000
            def unpack(self, fmt, address):
                return (0xe000000c, 1) if address == 0x2000 else (0, 6, 8)
            def read(self, address, size):
                return b"\0" * size
            def string(self, address):
                return {0x1000: "hello", 0x1006: "v@:"}[address]
        method = decode_list(Fake(), 0x2000)["methods"][0]
        self.assertEqual(
            {key: method[key] for key in ("selector", "types", "implementation")},
            {"selector": "hello", "types": "v@:",
             "implementation": "0x2018"})
        # This synthetic encoding omits frame/argument offsets; the raw bytes
        # are preserved and the parser reports the missing metadata explicitly.
        self.assertEqual(method["decoded_types"]["status"], "invalid")
        self.assertEqual(method["decoded_types"]["return_type"]["symbol"], "v")
        self.assertIn("missing_frame_size",
                      [issue["code"] for issue in method["decoded_types"]["issues"]])

    def test_bad_relative_list_stride(self):
        class Fake:
            def unpack(self, fmt, address):
                return (12, 1)
        with self.assertRaisesRegex(ValueError, "entry size"):
            list_targets(Fake(), 0x1001)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_IMAGE for Tahoe integration")
    def test_tahoe_appkit_integration(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        classes = {item["name"]: item for item in inventory(image)["classes"]}
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            app = classes["NSApplication"]
            instance = decode(cache, int(app["methods_address"], 16))["lists"]
            self.assertEqual(len(instance), 16)
            self.assertEqual(sum(item["count"] for item in instance), 915)
            self.assertTrue(any(
                method["selector"] == "dealloc" and method["types"] == "v16@0:8" and
                method["implementation"] == "0x7ff80763b4dd" and
                method["decoded_types"]["status"] == "ok"
                for method in instance[-1]["methods"]))
            meta = decode(cache, int(app["metaclass"]["methods_address"], 16))["lists"]
            self.assertTrue(any(method["selector"] == "sharedApplication" and
                                method["implementation"] == "0x7ff806d92b20"
                                for item in meta for method in item["methods"]))
            direct = decode(cache, int(classes["_NSSolarium"]["methods_address"], 16))
            self.assertEqual(direct["lists"][0]["methods"][0]["selector"], "init")
            color = decode(cache, int(classes["NSColor"]["methods_address"], 16))
            vector = next(method for group in color["lists"] for method in group["methods"]
                          if method["selector"] == "vectorRGBA")
            self.assertEqual(vector["types"], "16@0:8")
            self.assertEqual(vector["decoded_types"]["status"], "unknown")
            self.assertIsNone(vector["decoded_types"]["return_type"])
            self.assertEqual(vector["decoded_types"]["frame_size"], 16)
            self.assertEqual([item["offset"] for item in vector["decoded_types"]["arguments"]],
                             [0, 8])


if __name__ == "__main__":
    unittest.main()
