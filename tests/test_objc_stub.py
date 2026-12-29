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
from swift_stub import descriptor_details, descriptor_name  # noqa: E402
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
    def test_descriptor_thunk_and_rejection(self):
        class Memory:
            def __init__(self):
                self.data = bytearray(0x500)
                self.data[0x10:0x18] = b"\x55\x48\x89\xe5\x31\xff\x5d\xe9"
                struct.pack_into("<i", self.data, 0x18, 0x50 - 0x1c)
                self.data[0x50:0x53] = b"\x48\x8d\x35"
                self.data[0x57:0x5a] = b"\x48\x8d\x15"
                struct.pack_into("<i", self.data, 0x5a, 0x100 - 0x5e)
                self.data[0x5e] = 0xe9
                struct.pack_into("<Iiii", self.data, 0x100, 16, 0x180 - 0x104,
                                 0x200 - 0x108, 0x50 - 0x10c)
                struct.pack_into("<Iii", self.data, 0x180, 0, 0, 0x220 - 0x188)
                self.data[0x200:0x206] = b"Thing\0"
                self.data[0x220:0x224] = b"Mod\0"
            def read(self, address, size):
                if address < 0 or address + size > len(self.data):
                    raise ValueError("out of bounds")
                return self.data[address:address + size]
            def unpack(self, fmt, address):
                return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))
            def string(self, address):
                return bytes(self.data[address:self.data.index(0, address)]).decode()
            def pointer(self, address):
                return self.unpack("<Q", address)[0]
        memory = Memory()
        self.assertEqual(descriptor_name(memory, 0x10)["qualified_name"], "Mod.Thing")
        struct.pack_into("<Iii", memory.data, 0x1c0, 17 | 0x80, 0x180 - 0x1c4,
                         0x240 - 0x1c8)
        memory.data[0x240:0x246] = b"Outer\0"
        struct.pack_into("<i", memory.data, 0x104, 0x1c0 - 0x104)
        nested = descriptor_name(memory, 0x10)
        self.assertEqual(nested["qualified_name"], "Mod.Outer.Thing")
        self.assertTrue(nested["generic_context"])
        # Replace the nominal parent with an anonymous context and preserve
        # its chain without fabricating a qualified/runtime class name.
        struct.pack_into("<Ii", memory.data, 0x1c0, 2, 0x180 - 0x1c4)
        details = descriptor_details(memory, 0x10)
        self.assertEqual(details["context_status"], "non_nominal")
        self.assertIsNone(details["context_chain"]["qualified_name"])
        self.assertEqual([part["kind"] for part in details["context_chain"]["contexts"]],
                         ["module", "anonymous", "class"])
        self.assertIsNone(descriptor_name(memory, 0x10))
        struct.pack_into("<i", memory.data, 0x104, 0x180 - 0x104)
        alternate = bytes.fromhex(
            "488b05000000004885c0740331d2c3554889e5488d3500000000e8000000005dc3")
        memory.data[0x50:0x50 + len(alternate)] = alternate
        struct.pack_into("<i", memory.data, 0x50 + 22, 0x100 - (0x50 + 26))
        self.assertEqual(descriptor_name(memory, 0x10)["qualified_name"], "Mod.Thing")
        memory.data[0x50 + 10] = 0x75
        self.assertIsNone(descriptor_name(memory, 0x10))
        memory.data[0x50 + 10] = 0x74
        struct.pack_into("<i", memory.data, 0x10c, 1)
        self.assertIsNone(descriptor_name(memory, 0x10))
        struct.pack_into("<i", memory.data, 0x10c, 0x50 - 0x10c)
        struct.pack_into("<I", memory.data, 0x100, 16 | 0x80)
        self.assertIsNone(descriptor_name(memory, 0x10))
        struct.pack_into("<I", memory.data, 0x100, 16 | 0x100)
        self.assertIsNone(descriptor_name(memory, 0x10))
        struct.pack_into("<I", memory.data, 0x100, 16)
        struct.pack_into("<I", memory.data, 0x180, 0x100)
        self.assertIsNone(descriptor_name(memory, 0x10))
        details = descriptor_details(memory, 0x10)
        self.assertEqual(details["descriptor_address"], "0x100")
        self.assertEqual(details["context_status"], "unresolved")
        self.assertIn("reserved", details["context_error"])
        self.assertIsNone(descriptor_name(memory, 0x400))

    def test_call_initializer_metadata_accessor_forms(self):
        class Memory:
            def __init__(self):
                self.data = bytearray(0x900)
                struct.pack_into("<Iii", self.data, 0x480, 0, 0, 0x4c0 - 0x488)
                self.data[0x400:0x406] = b"Thing\0"
                self.data[0x4c0:0x4c4] = b"Mod\0"
                struct.pack_into("<Iiii", self.data, 0x300, 16,
                                 0x480 - 0x304, 0x400 - 0x308, 0x200 - 0x30c)
            def read(self, address, size):
                if address < 0 or address + size > len(self.data):
                    raise ValueError("out of bounds")
                return self.data[address:address + size]
            def unpack(self, fmt, address):
                return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))
            def string(self, address):
                return bytes(self.data[address:self.data.index(0, address)]).decode()
            def pointer(self, address):
                return self.unpack("<Q", address)[0]

        memory = Memory()
        initializer = bytearray(b"\x55\x48\x89\xe5\x31\xc0\x89\xc7\xe8"
                                b"\0\0\0\0\x5d\xc3")
        struct.pack_into("<i", initializer, 9, 0x200 - (0x10 + 13))
        memory.data[0x10:0x10 + len(initializer)] = initializer
        head = bytes.fromhex("554889e54883ec2048897de8488b05")
        mid_a = bytes.fromhex("31c989ca4883f800488945f0488955f87518488b7de8488d35")
        tail_a = bytes.fromhex("488945f0488955f8488b45f0488b55f84883c4205dc3")
        mid_b = bytes.fromhex("31c989ca4885c0488945f0488955f8751ceb00488b7de8488d35")
        tail_b = bytes.fromhex("488945f0488955f8eb00488b45f0488b55f84883c4205dc3")

        def metadata_accessor(mid, tail, lea_offset, lea_end):
            code = bytearray(head + b"\0\0\0\0" + mid + b"\0\0\0\0" +
                             b"\xe8\0\0\0\0" + tail)
            struct.pack_into("<i", code, lea_offset, 0x300 - lea_end)
            memory.data[0x200:0x200 + len(code)] = code

        metadata_accessor(mid_a, tail_a, 0x2c, 0x200 + 0x30)
        result = descriptor_name(memory, 0x10)
        self.assertEqual(result["qualified_name"], "Mod.Thing")
        self.assertEqual(result["descriptor_address"], "0x300")
        self.assertEqual(result["accessor_address"], "0x200")
        memory.data[0x200 + 0x24] = 0x19
        self.assertIsNone(descriptor_name(memory, 0x10))
        memory.data[0x200 + 0x24] = 0x18
        memory.data[0x10 + 14] = 0x90
        self.assertIsNone(descriptor_name(memory, 0x10))
        memory.data[0x10 + 14] = 0xc3
        struct.pack_into("<i", memory.data, 0x30c, 0)
        self.assertIsNone(descriptor_name(memory, 0x10))
        struct.pack_into("<i", memory.data, 0x30c, 0x200 - 0x30c)
        metadata_accessor(mid_b, tail_b, 0x2d, 0x200 + 0x31)
        self.assertEqual(descriptor_name(memory, 0x10)["qualified_name"], "Mod.Thing")
        memory.data[0x200 + 0x23] = 0x1d
        self.assertIsNone(descriptor_name(memory, 0x10))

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
            stripped = categories(image, cache, symbols={})
        stub = next(item["class"] for item in result["categories"]
                    if item["class"]["kind"] == "swift_stub")
        self.assertEqual(stub["name"], "_TtC12ExtensionKit32_EXRunningUIViewServiceExtension")
        self.assertEqual(stub["name_resolution"], "objc_class_symbol")
        self.assertEqual(stub["address"], "0x7ffb43b37a60")
        self.assertEqual(stub["initializer_address"], "0x7ffb1315d2c0")
        self.assertEqual(stub["swift_type"]["qualified_name"],
                         "ExtensionKit._EXRunningUIViewServiceExtension")
        stripped_stub = next(item["class"] for item in stripped["categories"]
                             if item["class"]["kind"] == "swift_stub")
        self.assertIsNone(stripped_stub["name"])
        self.assertEqual(stripped_stub["swift_type"], stub["swift_type"])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_GROUP_IMAGE for Tahoe integration")
    def test_tahoe_groupactivities_without_symbols(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = categories(image, cache, symbols={})
        stubs = [item["class"] for item in result["categories"]
                 if item["class"]["kind"] == "swift_stub"]
        self.assertEqual({stub["swift_type"]["qualified_name"] for stub in stubs}, {
            "GroupActivities.SystemCoordinatorHostConnection",
            "GroupActivities.SystemCoordinatorClientConnection"})
        self.assertTrue(all(stub["name"] is None for stub in stubs))

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_NEWS_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_NEWS_IMAGE for Tahoe integration")
    def test_tahoe_newsui2_alias_and_missing_symbol(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_NEWS_IMAGE"]).read_bytes())
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            with_symbols = categories(image, cache)
            without_symbols = categories(image, cache, symbols={})
        def by_type(result):
            return {item["class"]["swift_type"]["qualified_name"]: item["class"]
                    for item in result["categories"]
                    if item["class"]["kind"] == "swift_stub" and item["class"]["swift_type"]}
        named = by_type(with_symbols)
        stripped = by_type(without_symbols)
        alias = "NewsUI2.SceneDelegate"
        self.assertEqual(named[alias]["name"], "TSSceneDelegate")
        self.assertIsNone(stripped[alias]["name"])
        self.assertEqual(stripped[alias]["swift_type"], named[alias]["swift_type"])
        missing = "NewsUI2.RecipeFilterViewController"
        self.assertIsNone(named[missing]["name"])
        self.assertEqual(named[missing]["name_resolution"], "no_matching_objc_class_symbol")
        self.assertEqual(named[missing]["swift_type"], stripped[missing]["swift_type"])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE"),
                         "set OBJC_TEST_CACHE for Tahoe integration")
    def test_tahoe_call_initializer_metadata_accessor(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            variant_a = descriptor_name(cache, 0x7ffd034193a0)
            variant_b = descriptor_name(cache, 0x7ffe1735a990)
            anonymous_parent = descriptor_name(cache, 0x7ffa0c43d1f0)
            anonymous_details = descriptor_details(cache, 0x7ffa0c43d1f0)
        self.assertEqual(variant_a["qualified_name"], "MacinTalk.MTMacinTalkAUSPAudioUnit")
        self.assertEqual(variant_a["descriptor_address"], "0x7ffd03433a2c")
        self.assertEqual(variant_a["accessor_address"], "0x7ffd0340ccd0")
        self.assertEqual(variant_b["qualified_name"],
                         "ImagePlaygroundInternal.MagicViewController")
        self.assertEqual(variant_b["descriptor_address"], "0x7ffe1773c630")
        self.assertEqual(variant_b["accessor_address"], "0x7ffe1735a8c0")
        self.assertIsNone(anonymous_parent)
        self.assertEqual(anonymous_details["descriptor_address"], "0x7ffa0c4fb3d8")
        self.assertEqual(anonymous_details["context_status"], "non_nominal")
        chain = anonymous_details["context_chain"]
        self.assertIsNone(chain["qualified_name"])
        self.assertEqual([part["kind"] for part in chain["contexts"]],
                         ["module", "anonymous", "class"])
        self.assertEqual(chain["contexts"][0]["name"], "MailUI")
        self.assertEqual(chain["contexts"][2]["name"], "HighlightedMessageViewController")
        anonymous = chain["contexts"][1]
        self.assertEqual(anonymous["address"], "0x7ffa0c4fb3cc")
        self.assertTrue(anonymous["has_mangled_name"])
        self.assertTrue(anonymous["mangled_context_name"]["mangled_text"].startswith(
            "$s6MailUI32HighlightedMessageViewController"))


if __name__ == "__main__":
    unittest.main()
