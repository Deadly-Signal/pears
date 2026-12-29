#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Swift context-chain tests for nominal, extension and anonymous contexts."""

import os
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from macho import MachO  # noqa: E402
from swift_context import (anonymous_context, context_chain,  # noqa: E402
                           extension_context, nominal_context)


class Memory:
    def __init__(self, size=0x400):
        self.data = bytearray(size)

    def descriptor(self, address, kind, parent, text, generic=False, indirect=False,
                   kind_flags=0, extra_flags=0):
        name_address = address + 0x100
        self.data[name_address:name_address + len(text) + 1] = text.encode() + b"\0"
        rel = parent - (address + 4) if parent else 0
        if indirect:
            rel |= 1
        flags = kind | extra_flags | (kind_flags << 16) | (0x80 if generic else 0)
        struct.pack_into("<Iii", self.data, address, flags,
                         rel, name_address - (address + 8))

    def put_string(self, address, value):
        raw = value if isinstance(value, bytes) else value.encode()
        self.data[address:address + len(raw) + 1] = raw + b"\0"
        return address

    def extension(self, address, parent, extended, generic=False, indirect=False,
                  kind_flags=0, extra_flags=0, extended_address=None):
        if extended_address is None:
            extended_address = address + 0x100
            self.put_string(extended_address, extended)
        rel = parent - (address + 4) if parent else 0
        if indirect:
            rel |= 1
        flags = 1 | extra_flags | (kind_flags << 16) | (0x80 if generic else 0)
        struct.pack_into("<Iii", self.data, address, flags,
                         rel, extended_address - (address + 8))
        return extended_address

    def anonymous(self, address, parent, mangled=None, generic=False, indirect=False,
                  kind_flags=None, extra_flags=0, name_field_offset=8,
                  mangled_address=None):
        if mangled is not None and mangled_address is None:
            mangled_address = address + 0x100
            self.put_string(mangled_address, mangled)
        if mangled is not None:
            kind_flags = (kind_flags or 0) | 1
        kind_flags = kind_flags or 0
        rel = parent - (address + 4) if parent else 0
        if indirect:
            rel |= 1
        flags = 2 | extra_flags | (kind_flags << 16) | (0x80 if generic else 0)
        struct.pack_into("<Ii", self.data, address, flags, rel)
        if mangled is not None:
            field = address + name_field_offset
            struct.pack_into("<i", self.data, field, mangled_address - field)
        return mangled_address

    def generic_header(self, address, parameters=0, requirements=0, key_args=0,
                       flags=0):
        struct.pack_into("<HHHH", self.data, address,
                         parameters, requirements, key_args, flags)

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

    def test_indirect_parent_uses_cache_pointer_fixups(self):
        class FixedMemory(Memory):
            def pointer(self, address):
                self.asserted_slot = address
                return 0x40
        cache = FixedMemory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.descriptor(0x80, 16, 0xc0, "Inner", indirect=True)
        # The stored word is deliberately not the resolved parent.
        struct.pack_into("<Q", cache.data, 0xc0, 0xdead)
        self.assertEqual(nominal_context(cache, 0x80)["qualified_name"], "Module.Inner")
        self.assertEqual(cache.asserted_slot, 0xc0)

    def test_extension_chain_and_raw_extended_context(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        extended = cache.extension(0x80, 0x40, "$s4Mod3FooV")
        result = context_chain(cache, 0x80)
        self.assertEqual(result["kind"], "extension")
        self.assertFalse(result["nominal"])
        self.assertIsNone(result["qualified_name"])
        self.assertFalse(result["generic_context"])
        self.assertEqual([part["kind"] for part in result["contexts"]],
                         ["module", "extension"])
        extension = result["contexts"][1]
        self.assertEqual(extension["flags"], "0x1")
        self.assertIsNone(extension["name"])
        self.assertIsNone(extension["generic_header"])
        self.assertEqual(extension["extended_context"], {
            "address": hex(extended),
            "raw_hex": b"$s4Mod3FooV".hex(),
            "mangled_text": "$s4Mod3FooV",
            "has_symbolic_references": False,
            "status": "terminated",
        })
        self.assertEqual(extension_context(cache, 0x80), result)
        with self.assertRaisesRegex(ValueError, "not a Swift anonymous"):
            anonymous_context(cache, 0x80)
        with self.assertRaisesRegex(ValueError, "unsupported"):
            nominal_context(cache, 0x80)

    def test_anonymous_named_unnamed_and_symbolic_mangled_names(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.anonymous(0x80, 0x40, kind_flags=0)
        unnamed = context_chain(cache, 0x80)
        self.assertEqual(unnamed["kind"], "anonymous")
        self.assertIsNone(unnamed["qualified_name"])
        self.assertFalse(unnamed["nominal"])
        part = unnamed["contexts"][1]
        self.assertEqual(part["flags"], "0x2")
        self.assertIsNone(part["name"])
        self.assertFalse(part["has_mangled_name"])
        self.assertIsNone(part["mangled_context_name"])
        with self.assertRaisesRegex(ValueError, "unsupported"):
            nominal_context(cache, 0x80)
        with self.assertRaisesRegex(ValueError, "not a Swift extension"):
            extension_context(cache, 0x80)

        mangled_address = cache.anonymous(0x90, 0x40, "$s4Mod3FooV")
        named = anonymous_context(cache, 0x90)
        part = named["contexts"][1]
        self.assertTrue(part["has_mangled_name"])
        self.assertEqual(part["mangled_context_name"]["address"],
                         hex(mangled_address))
        self.assertEqual(part["mangled_context_name"]["mangled_text"],
                         "$s4Mod3FooV")

        # Symbolic payload contains zero bytes and must not terminate the name.
        symbolic = b"\x01\x40\x00\x00\x00\xff"
        symbolic_address = cache.put_string(0x300, symbolic)
        cache.anonymous(0xa0, 0x40, mangled=b"\x01",
                        mangled_address=symbolic_address)
        result = context_chain(cache, 0xa0)
        raw = result["contexts"][1]["mangled_context_name"]
        self.assertEqual(raw["raw_hex"], symbolic.hex())
        self.assertTrue(raw["has_symbolic_references"])
        self.assertIsNone(raw["mangled_text"])
        self.assertEqual(raw["status"], "terminated")

    def test_mixed_parent_chains_and_indirect_extension_parent(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.extension(0x80, 0x200, "$s4Mod3FooV", indirect=True)
        struct.pack_into("<Q", cache.data, 0x200, 0x40)
        cache.anonymous(0xa0, 0x80, kind_flags=0)
        result = context_chain(cache, 0xa0)
        self.assertEqual([part["kind"] for part in result["contexts"]],
                         ["module", "extension", "anonymous"])
        extension = result["contexts"][1]
        self.assertEqual(extension["parent_address"], "0x40")
        self.assertTrue(extension["parent_indirect"])
        self.assertEqual(result["contexts"][2]["parent_address"], "0x80")

        # A nominal type nested below an anonymous context is not nominal-only.
        cache.descriptor(0xb0, 17, 0xa0, "Nested")
        general = context_chain(cache, 0xb0)
        self.assertEqual(general["contexts"][-1]["name"], "Nested")
        self.assertIsNone(general["qualified_name"])
        self.assertFalse(general["nominal"])
        with self.assertRaisesRegex(ValueError, "unsupported"):
            nominal_context(cache, 0xb0)

    def test_generic_extension_header(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.extension(0x80, 0x40, "$s4Mod3FooV", generic=True)
        cache.generic_header(0x8c, parameters=1, requirements=2, key_args=3)
        struct.pack_into("<B", cache.data, 0x94, 0x80)
        result = context_chain(cache, 0x80)
        self.assertTrue(result["generic_context"])
        header = result["contexts"][1]["generic_header"]
        self.assertEqual(header["address"], "0x8c")
        self.assertEqual((header["parameter_count"], header["requirement_count"],
                          header["key_argument_count"], header["flags"]),
                         (1, 2, 3, "0x0"))
        self.assertEqual(header["trailing_end"], hex(0x8c + 8 + 1 + 3 + 2 * 12))

    def test_generic_anonymous_name_alignment_and_all_trailing_sections(self):
        cache = Memory(size=0x800)
        cache.descriptor(0x40, 0, 0, "Module")
        cache.put_string(0x400, b"N")
        cache.anonymous(0x100, 0x40, generic=True, name_field_offset=0x34,
                        mangled=b"N", mangled_address=0x400)
        # Header at 0x108: no params/requirements; all optional flags set.
        cache.generic_header(0x108, flags=7)
        cursor = 0x110
        struct.pack_into("<HH", cache.data, cursor, 1, 1)       # one pack
        struct.pack_into("<HHHH", cache.data, cursor + 4,
                         0, 1, 0, 0)                           # pack record
        cursor += 12
        struct.pack_into("<HH", cache.data, cursor, 1, 1)       # inverted bit 0
        struct.pack_into("<IiI", cache.data, cursor + 4, 31, 0, 99)
        cursor += 16
        struct.pack_into("<II", cache.data, cursor, 1, 0)       # one value type
        cursor += 8
        self.assertEqual(cursor, 0x134)
        result = anonymous_context(cache, 0x100)
        part = result["contexts"][1]
        self.assertTrue(part["generic"])
        self.assertEqual(part["generic_header"]["trailing_end"], "0x134")
        self.assertEqual(part["mangled_context_name"]["address"], "0x400")
        self.assertEqual(part["mangled_context_name"]["raw_hex"], "4e")
        self.assertEqual(part["mangled_context_name"]["mangled_text"], "N")

        # Parameter bytes are padded to a four-byte requirement boundary, and
        # the following anonymous mangled-name pointer is also aligned.
        cache.data[:] = bytes(len(cache.data))
        cache.descriptor(0x40, 0, 0, "Module")
        cache.put_string(0x400, "Name")
        cache.anonymous(0x100, 0x40, generic=True, name_field_offset=0x14,
                        mangled="Name", mangled_address=0x400)
        cache.generic_header(0x108, parameters=1, key_args=1)
        struct.pack_into("<B", cache.data, 0x110, 0x80)
        result = context_chain(cache, 0x100)
        self.assertEqual(result["contexts"][1]["mangled_context_name"]
                         ["mangled_text"], "Name")

    def test_validity_checks_for_flags_fields_and_cycles(self):
        cases = [
            ("extension missing extended", lambda c: c.extension(
                0x80, 0x40, None, extended_address=0x80 + 8), "missing"),
            ("extension reserved", lambda c: c.extension(
                0x80, 0x40, "$s4Mod3FooV", extra_flags=0x100), "unsupported"),
            ("extension invertible", lambda c: c.extension(
                0x80, 0x40, "$s4Mod3FooV", extra_flags=0x20), "unsupported"),
            ("extension kind flags", lambda c: c.extension(
                0x80, 0x40, "$s4Mod3FooV", kind_flags=1), "unsupported"),
            ("anonymous kind flags", lambda c: c.anonymous(
                0x80, 0x40, kind_flags=2), "unsupported"),
            ("anonymous reserved", lambda c: c.anonymous(
                0x80, 0x40, extra_flags=0x100), "unsupported"),
            ("anonymous invertible", lambda c: c.anonymous(
                0x80, 0x40, extra_flags=0x20), "unsupported"),
            ("anonymous missing name", lambda c: (
                c.anonymous(0x80, 0x40, kind_flags=1),
                struct.pack_into("<i", c.data, 0x88, 0)), "missing"),
            ("anonymous missing parent", lambda c: c.anonymous(
                0x80, 0, kind_flags=0), "missing parent"),
            ("null indirect parent", lambda c: (
                c.anonymous(0x80, 0x200, kind_flags=0),
                struct.pack_into("<i", c.data, 0x84, 0x200 - 0x84 | 1),
                struct.pack_into("<Q", c.data, 0x200, 0)), "null indirect"),
        ]
        for name, build, pattern in cases:
            with self.subTest(name=name):
                cache = Memory()
                cache.descriptor(0x40, 0, 0, "Module")
                try:
                    build(cache)
                except struct.error:
                    pass
                with self.assertRaisesRegex(ValueError, pattern):
                    context_chain(cache, 0x80)

        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.anonymous(0x80, 0x80, kind_flags=0)
        with self.assertRaisesRegex(ValueError, "cyclic"):
            context_chain(cache, 0x80)

        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.descriptor(0x60, 16, 0x40, "Type")
        cache.extension(0x80, 0x60, "$s4Mod4TypeV")
        with self.assertRaisesRegex(ValueError, "must be module"):
            context_chain(cache, 0x80)

        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.extension(0x80, 0x40, "$s4Mod3FooV", generic=True)
        cache.generic_header(0x8c, flags=8)
        with self.assertRaisesRegex(ValueError, "generic flags"):
            context_chain(cache, 0x80)

        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        cache.extension(0x80, 0x40, "$s4Mod3FooV")
        cache.put_string(0x180, "")
        cache.extension(0x80, 0x40, None, extended_address=0x180)
        with self.assertRaisesRegex(ValueError, "empty"):
            context_chain(cache, 0x80)

    def test_unsupported_kinds_and_protocol_alpha(self):
        cache = Memory()
        cache.descriptor(0x40, 0, 0, "Module")
        for kind in (3, 4, 19, 31):
            with self.subTest(kind=kind):
                cache.descriptor(0x80, kind, 0x40, "Other")
                with self.assertRaisesRegex(ValueError, "unsupported"):
                    context_chain(cache, 0x80)
                with self.assertRaisesRegex(ValueError, "unsupported"):
                    nominal_context(cache, 0x80)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_GROUP_IMAGE for Tahoe integration")
    def test_tahoe_groupactivities_generic_and_nested(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            generic = nominal_context(cache, 0x7ffb13969be8)
            nested = nominal_context(cache, 0x7ffb13969c44)
            extension = context_chain(cache, 0x7ffb1396a8cc)
            anonymous = context_chain(cache, 0x7ffb13969e6c)
        self.assertEqual(generic["qualified_name"], "GroupActivities.GroupSession")
        self.assertTrue(generic["generic_context"])
        self.assertEqual(nested["qualified_name"], "GroupActivities.GroupSession.State")
        self.assertTrue(nested["generic_context"])
        self.assertEqual([part["kind"] for part in nested["contexts"]],
                         ["module", "class", "enum"])
        self.assertEqual(extension["contexts"][-1]["generic_header"]["trailing_end"],
                         "0x7ffb1396a8fc")
        self.assertEqual(anonymous["contexts"][-1]["kind"], "anonymous")

    @unittest.skipUnless(os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_GROUP_IMAGE for extracted GroupActivities")
    def test_extracted_groupactivities_anonymous_and_extension(self):
        class ImageMemory(MachO):
            def pointer(self, address):
                return self.unpack("<Q", address)[0]

        image = ImageMemory(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        anonymous = context_chain(image, 0x7ffb13969e6c)
        self.assertEqual(anonymous["kind"], "anonymous")
        self.assertIsNone(anonymous["qualified_name"])
        self.assertEqual([part["kind"] for part in anonymous["contexts"]],
                         ["module", "struct", "anonymous"])
        self.assertEqual(anonymous["contexts"][0]["name"], "GroupActivities")
        self.assertEqual(anonymous["contexts"][1]["name"], "AnyGroupActivity")
        self.assertEqual(anonymous["contexts"][1]["flags"], "0x110051")
        self.assertFalse(anonymous["contexts"][2]["has_mangled_name"])
        self.assertIsNone(anonymous["contexts"][2]["mangled_context_name"])

        plain = context_chain(image, 0x7ffb1396ddf8)
        self.assertEqual(plain["kind"], "extension")
        self.assertFalse(plain["generic_context"])
        self.assertEqual(plain["contexts"][1]["extended_context"]["mangled_text"],
                         "So14NSItemProviderC")
        self.assertEqual(plain["contexts"][1]["address"], "0x7ffb1396ddf8")

        symbolic = context_chain(image, 0x7ffb1396ca1c)
        extended = symbolic["contexts"][1]["extended_context"]
        self.assertTrue(extended["has_symbolic_references"])
        self.assertEqual(extended["raw_hex"], "026da56d2c")
        self.assertIsNone(extended["mangled_text"])

        generic = context_chain(image, 0x7ffb1396a8cc)
        self.assertTrue(generic["generic_context"])
        extension = generic["contexts"][1]
        self.assertEqual(extension["flags"], "0xc1")
        self.assertEqual(extension["extended_context"]["mangled_text"], "x")
        header = extension["generic_header"]
        self.assertEqual((header["parameter_count"], header["requirement_count"],
                          header["key_argument_count"], header["flags"]),
                         (1, 2, 3, "0x0"))
        self.assertEqual(header["trailing_end"], "0x7ffb1396a8fc")


if __name__ == "__main__":
    unittest.main()
