#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Host tests for the Objective-C class inventory and bounded Mach-O reader."""

import importlib.util
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from inventory import inventory  # noqa: E402
from macho import MachO  # noqa: E402


def image_fixture():
    data = bytearray(0x500)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 1, 152)
    struct.pack_into("<II", data, 32, 0x19, 152)
    struct.pack_into("<QQQQ", data, 56, 0x1000, len(data), 0, len(data))
    struct.pack_into("<I", data, 96, 1)
    data[104:120] = b"__objc_classlist"
    data[120:136] = b"__DATA_CONST\0\0\0\0"
    struct.pack_into("<QQ", data, 136, 0x1200, 8)
    struct.pack_into("<Q", data, 0x200, 0x1210)
    struct.pack_into("<QQQQQ", data, 0x210, 0x1250, 0, 0, 0, 0x1290)
    struct.pack_into("<QQQQQ", data, 0x250, 0x1250, 0, 0, 0, 0x12e0)
    struct.pack_into("<IIIIQQQQQQQ", data, 0x290, 0, 8, 16, 0, 0,
                     0x1350, 0x1401, 0, 0x1370, 0, 0)
    struct.pack_into("<IIIIQQQQQQQ", data, 0x2e0, 1, 0, 40, 0, 0,
                     0x1350, 0, 0, 0, 0, 0)
    data[0x350:0x356] = b"Thing\0"
    data[0x360:0x366] = b"value\0"
    data[0x366:0x368] = b"i\0"
    struct.pack_into("<IIQQQII", data, 0x370, 32, 1, 0x13a0,
                     0x1360, 0x1366, 2, 4)
    struct.pack_into("<I", data, 0x3a0, 8)
    return data


class InventoryTests(unittest.TestCase):
    def test_class_metaclass_and_ivar(self):
        result = inventory(MachO(image_fixture()))
        self.assertEqual(result["class_count"], 1)
        cls = result["classes"][0]
        self.assertEqual(cls["name"], "Thing")
        self.assertEqual(cls["methods_address"], "0x1401")
        self.assertEqual(cls["metaclass"]["flags"], 1)
        self.assertEqual(cls["ivars"][0],
                         {"name": "value", "type": "i", "offset": 8,
                          "alignment_log2": 2, "size": 4})

    def test_truncated_and_unmapped(self):
        with self.assertRaises(ValueError):
            MachO(b"\0" * 32)
        image = MachO(image_fixture())
        with self.assertRaises(ValueError):
            image.read(0x14ff, 2)

    def test_invalid_ivar_stride(self):
        data = image_fixture()
        struct.pack_into("<I", data, 0x370, 8)
        with self.assertRaises(ValueError):
            inventory(MachO(data))


if __name__ == "__main__":
    unittest.main()
