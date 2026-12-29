#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Host tests for the Objective-C class inventory and bounded Mach-O reader."""

import importlib.util
import os
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from inventory import inventory  # noqa: E402
from macho import MachO  # noqa: E402
from ivar_layout import decode_layout  # noqa: E402
from metadata import protocol_section  # noqa: E402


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
    def test_list_membership_and_alternate_segments(self):
        image = MachO(image_fixture())
        image.sections = {("__DATA", "__objc_nlclslist"): (0x1200, 8)}
        self.assertEqual(inventory(image)["class_count"], 1)
        image.sections["__DATA_DIRTY", "__objc_classlist"] = (0x1200, 8)
        result = inventory(image)
        self.assertEqual(result["class_count"], 1)
        self.assertEqual([s["section"] for s in result["classes"][0]["class_list_slots"]],
                         ["__DATA,__objc_nlclslist", "__DATA_DIRTY,__objc_classlist"])
        image.sections["__DATA", "__objc_protolist"] = (0x1200, 8)
        self.assertEqual(protocol_section(image), (0x1210,))
        image.sections["__DATA", "__objc_nlclslist"] = (0x1200, 7)
        with self.assertRaisesRegex(ValueError, "size"):
            inventory(image)
        image.sections["__DATA", "__objc_nlclslist"] = (0x1208, 8)
        with self.assertRaisesRegex(ValueError, "null"):
            inventory(image)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_IMAGE"), "set OBJC_TEST_IMAGE for Tahoe")
    def test_tahoe_non_lazy_classes(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        classes = inventory(image)["classes"]
        self.assertEqual(len(classes), 2573)
        self.assertCountEqual([c["name"] for c in classes for s in c["class_list_slots"]
                               if s["section"].endswith(",__objc_nlclslist")],
                              ["NSApplication", "NSBinder", "NSNextStepFrame", "NSColor"])
    def test_ivar_layout_runs_and_errors(self):
        class Memory:
            def __init__(self, data):
                self.data = data
            def read(self, address, size):
                if address + size > len(self.data):
                    raise ValueError("unmapped")
                return self.data[address:address + size]

        image = Memory(b"\xff\x02\x31\x00")
        result = decode_layout(image, 1, 48)
        self.assertEqual(result["raw_hex"], "023100")
        self.assertEqual(result["runs"][-1]["scan_start_word"], 5)
        self.assertEqual(result["status"], "ok")
        self.assertIsNone(decode_layout(image, 0, 48))
        self.assertEqual(decode_layout(Memory(b"\x00\xff"), 1, 8)["status"],
                         "out_of_bounds")
        self.assertEqual(decode_layout(Memory(b"\x00\x01"), 1, 16)["status"],
                         "unreadable")

    def test_metaclass_union_is_not_a_layout(self):
        data = bytearray(image_fixture())
        struct.pack_into("<I", data, 0x2e0, 1)
        struct.pack_into("<Q", data, 0x2f0, 0xdead)
        meta = inventory(MachO(data))["classes"][0]["metaclass"]
        self.assertEqual(meta["non_metaclass_address"], "0xdead")
        self.assertIsNone(meta["ivar_layout"])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_IMAGE"), "set OBJC_TEST_IMAGE for Tahoe")
    def test_tahoe_appkit_ivar_layout(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        cls = next(x for x in inventory(image)["classes"] if x["name"] == "_NCPushRegistration")
        self.assertEqual(cls["ivar_layout"]["raw_hex"], "023100")
        self.assertEqual(cls["ivar_layout"]["runs"][-1]["scan_start_word"], 5)
        self.assertEqual(cls["weak_ivar_layout"]["raw_hex"], "4100")
        self.assertEqual(cls["weak_ivar_layout"]["runs"][0]["scan_start_word"], 4)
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
