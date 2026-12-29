#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Swift generic signature tests."""

import os
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from macho import MachO  # noqa: E402
from swift_generic import generic_signature, requirement_target, validate_protocol_target  # noqa: E402


class Memory:
    def __init__(self, size=0x200):
        self.data = bytearray(size)

    def read(self, address, size):
        if address < 0 or size < 0 or address + size > len(self.data):
            raise ValueError("unmapped memory")
        return self.data[address:address + size]

    def unpack(self, fmt, address):
        return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))

    def pointer(self, address):
        return self.unpack("<Q", address)[0]


class GenericTests(unittest.TestCase):
    @unittest.skipUnless(os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_GROUP_IMAGE for extracted GroupActivities")
    def test_extracted_groupactivities_protocol_header(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        result = validate_protocol_target(image, 0x7ffb1396a6fc, False)
        self.assertEqual(result["status"], "validated_fixed_header")
        self.assertEqual(result["descriptor_flags"], "0x30043")

    @unittest.skipUnless(os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_GROUP_IMAGE for extracted GroupActivities")
    def test_extracted_same_type_symbolic_reference(self):
        class ImageMemory(MachO):
            def pointer(self, address):
                return self.unpack("<Q", address)[0]
        image = ImageMemory(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        result = generic_signature(image, 0x7ffb1396ae2c)
        target = next(req["target"] for req in result["requirements"]
                      if req["kind"] == "same_type")
        self.assertEqual(target["address"], "0x7ffb1395ff9a")
        self.assertEqual(target["symbolic_name"]["raw_hex"], "02bd38732c")
        self.assertEqual(target["symbolic_name"]["status"], "terminated")
        self.assertEqual(target["symbolic_name"]["references"][0]["status"],
                         "slot_address_computed")

    def fixture(self, kind=16):
        memory = Memory()
        struct.pack_into("<I", memory.data, 0x20, kind | 0x80)
        header = 0x20 + (44 if kind == 16 else 28)
        struct.pack_into("<iiHHHH", memory.data, header, 4, -4, 3, 2, 2, 0)
        memory.data[header + 16:header + 19] = bytes([0x80, 0x81, 0x02])
        base = header + 20
        struct.pack_into("<IiI", memory.data, base, 0x80, -8, 0x12345679)
        struct.pack_into("<IiI", memory.data, base + 12, 0x1f, 12, 0)
        return memory, header, base

    def test_class_and_value_type_signatures(self):
        for kind in (16, 17, 18):
            with self.subTest(kind=kind):
                memory, header, base = self.fixture(kind)
                result = generic_signature(memory, 0x20)
                self.assertEqual(result["header_address"], hex(header))
                self.assertEqual(result["parameter_count"], 3)
                self.assertEqual([item["kind"] for item in result["parameters"]],
                                 ["type", "type_pack", "value"])
                self.assertEqual([item["kind"] for item in result["requirements"]],
                                 ["protocol", "layout"])
                self.assertEqual(result["requirements"][0]["subject_address"], hex(base - 4))
                self.assertEqual(result["requirements"][0]["target_raw"], "0x12345679")
                self.assertFalse(result["trailing_generic_metadata_decoded"])
                self.assertIsNone(result["pack_shape"])

    def test_pack_shape_records_and_unknowns(self):
        memory, header, base = self.fixture()
        struct.pack_into("<H", memory.data, header + 14, 1)
        # One key type pack and one key pack requirement.
        struct.pack_into("<I", memory.data, base, 0xa0)
        start = base + 24
        struct.pack_into("<HH", memory.data, start, 2, 1)
        struct.pack_into("<HHHH", memory.data, start + 4, 0, 1, 0, 0)
        struct.pack_into("<HHHH", memory.data, start + 12, 1, 3, 0, 7)
        shape = generic_signature(memory, 0x20)["pack_shape"]
        self.assertEqual((shape["pack_count"], shape["shape_class_count"],
                          shape["expected_pack_count"]), (2, 1, 2))
        self.assertEqual(shape["invariant_violations"], [])
        self.assertEqual([r["kind"] for r in shape["records"]],
                         ["metadata", "witness_table"])
        self.assertEqual(shape["records"][1]["unused"], 7)
        self.assertEqual(shape["records"][0]["invariant_violations"], [])
        struct.pack_into("<H", memory.data, start + 12, 99)
        record = generic_signature(memory, 0x20)["pack_shape"]["records"][1]
        self.assertEqual((record["kind"], record["kind_raw"]), ("unknown", 99))

    def test_pack_shape_invariants(self):
        memory, header, base = self.fixture()
        struct.pack_into("<H", memory.data, header + 14, 1)
        start = base + 24
        struct.pack_into("<HH", memory.data, start, 4, 1)
        for i, record in enumerate(((1, 4, 0, 0), (1, 2, 1, 0),
                                    (0, 5, 0, 0), (0, 3, 0, 0))):
            struct.pack_into("<HHHH", memory.data, start + 4 + i * 8, *record)
        shape = generic_signature(memory, 0x20)["pack_shape"]
        self.assertIn("pack_count_mismatch", shape["invariant_violations"])
        self.assertEqual(shape["records"][1]["invariant_violations"],
                         ["shape_class_out_of_range", "index_out_of_order"])
        self.assertIn("metadata_after_witness_table",
                      shape["records"][2]["invariant_violations"])
        self.assertIn("index_out_of_order", shape["records"][3]["invariant_violations"])

    def test_pack_shape_zero_count_and_truncation(self):
        memory, header, base = self.fixture()
        struct.pack_into("<H", memory.data, header + 14, 1)
        start = base + 24
        struct.pack_into("<HH", memory.data, start, 0, 0)
        shape = generic_signature(memory, 0x20)["pack_shape"]
        self.assertEqual(shape["records"], [])
        self.assertIn("pack_count_mismatch", shape["invariant_violations"])
        for length in (start + 3, start + 4 + 7):
            with self.subTest(length=length):
                memory, header, base = self.fixture()
                struct.pack_into("<H", memory.data, header + 14, 1)
                struct.pack_into("<HH", memory.data, start, 1, 1)
                del memory.data[length:]
                with self.assertRaisesRegex(ValueError, "unmapped"):
                    generic_signature(memory, 0x20)
        memory, header, base = self.fixture()
        struct.pack_into("<H", memory.data, header + 14, 1)
        struct.pack_into("<HH", memory.data, start, 0xffff, 1)
        with self.assertRaisesRegex(ValueError, "unmapped"):
            generic_signature(memory, 0x20)

    def test_unknown_flags_non_generic_and_truncated(self):
        memory, header, base = self.fixture()
        memory.data[header + 16] = 0xc5
        struct.pack_into("<I", memory.data, base, 0x9e)
        result = generic_signature(memory, 0x20)
        self.assertEqual(result["parameters"][0]["kind"], "unknown")
        self.assertEqual(result["parameters"][0]["reserved_bits"], 0x40)
        self.assertEqual(result["requirements"][0]["kind"], "unknown")
        struct.pack_into("<I", memory.data, 0x20, 16)
        self.assertIsNone(generic_signature(memory, 0x20))
        struct.pack_into("<I", memory.data, 0x20, 16 | 0x180)
        with self.assertRaisesRegex(ValueError, "unsupported"):
            generic_signature(memory, 0x20)
        memory, header, _ = self.fixture()
        struct.pack_into("<H", memory.data, header + 10, 0xffff)
        with self.assertRaisesRegex(ValueError, "unmapped"):
            generic_signature(memory, 0x20)

    def test_tagged_protocol_targets(self):
        memory, _, base = self.fixture()
        field = base + 8
        for tag in range(4):
            with self.subTest(tag=tag):
                struct.pack_into("<I", memory.data, field, 0x40 | tag)
                struct.pack_into("<Q", memory.data, field + 0x40, 0x1234)
                target = generic_signature(memory, 0x20)["requirements"][0]["target"]
                self.assertEqual(target["objc"], bool(tag & 2))
                self.assertEqual(target["indirect"], bool(tag & 1))
                self.assertEqual(target["address"],
                                 hex(0x1234 if tag & 1 else field + 0x40))
                self.assertEqual(target["status"],
                                 "pointer_read" if tag & 1 else "address_computed")

    def test_signed_offsets_and_union_kinds(self):
        memory, _, base = self.fixture()
        field = base + 8
        struct.pack_into("<I", memory.data, field, (-0x20 & 0xffffffff) | 1)
        struct.pack_into("<Q", memory.data, field - 0x20, 0x1234)
        target = generic_signature(memory, 0x20)["requirements"][0]["target"]
        self.assertEqual(target["slot_address"], hex(field - 0x20))
        self.assertEqual(target["address"], "0x1234")
        for kind in (1, 2, 4):
            struct.pack_into("<I", memory.data, base, kind)
            struct.pack_into("<I", memory.data, field, 0xfffffff9)
            target = generic_signature(memory, 0x20)["requirements"][0]["target"]
            self.assertEqual(target["address"], hex(field - 7))
            self.assertEqual(target["kind"], "symbolic_mangled_type")
        struct.pack_into("<I", memory.data, base, 3)
        struct.pack_into("<I", memory.data, field, 0x41)
        struct.pack_into("<Q", memory.data, field + 0x40, 0x5678)
        self.assertEqual(generic_signature(memory, 0x20)["requirements"][0]
                         ["target"]["address"], "0x5678")
        struct.pack_into("<II", memory.data, base + 12, 31, 0)
        struct.pack_into("<I", memory.data, base + 20, 0x12345678)
        self.assertEqual(generic_signature(memory, 0x20)["requirements"][1]
                         ["target"], {"kind": "layout", "value": 0x12345678})
        struct.pack_into("<I", memory.data, base, 30)
        self.assertEqual(generic_signature(memory, 0x20)["requirements"][0]
                         ["target"], {"kind": "unknown"})

    def test_bad_indirect_slots_and_zero_offset(self):
        memory, _, base = self.fixture()
        field = base + 8
        for raw, status in ((0, "invalid_offset"), (1, "invalid_offset"),
                            (0x1001, "unmapped_slot"), (0x41, "null_pointer")):
            with self.subTest(raw=raw):
                struct.pack_into("<I", memory.data, field, raw)
                target = generic_signature(memory, 0x20)["requirements"][0]["target"]
                self.assertEqual(target["status"], status)
                self.assertIsNone(target["address"])

    def test_protocol_fixed_header_validation(self):
        memory = Memory()
        field, descriptor = 0x20, 0x80
        # Protocol context descriptor, with a relative name at offset 8.
        struct.pack_into("<IIiIIi", memory.data, descriptor, 3, 0, 0x18, 0, 0, 0)
        memory.data[0xa0:0xa4] = b"Foo\0"
        target = requirement_target(memory, field, 0, descriptor - field)
        self.assertEqual(target["status"], "address_computed")
        self.assertEqual(target["validation"]["status"], "validated_fixed_header")
        for flags, status in ((0, "invalid_descriptor_kind"),
                              (0x103, "unknown_descriptor_version")):
            struct.pack_into("<I", memory.data, descriptor, flags)
            self.assertEqual(requirement_target(memory, field, 0, descriptor - field)
                             ["validation"]["status"], status)
        struct.pack_into("<I", memory.data, descriptor, 3)
        for name, status in ((0, "invalid_name_offset"), (0x1000, "unmapped_name"),
                             (0x19, "invalid_name")):
            struct.pack_into("<i", memory.data, descriptor + 8, name)
            if name == 0x19:
                memory.data[0xa1] = 0
            self.assertEqual(requirement_target(memory, field, 0, descriptor - field)
                             ["validation"]["status"], status)
        self.assertEqual(requirement_target(memory, field, 0, 0x1000)
                         ["validation"]["status"], "unmapped_target")
        objc = requirement_target(memory, field, 0, (descriptor - field) | 2)
        self.assertEqual(objc["validation"]["status"], "unknown_objc_layout")
        self.assertEqual(requirement_target(memory, field, 0, 0x1002)
                         ["validation"]["status"], "unmapped_target")
        # Truncated fixed header is not a validated descriptor.
        self.assertEqual(requirement_target(memory, field, 0, 0x1d0)
                         ["validation"]["status"], "unmapped_target")

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_GROUP_IMAGE for Tahoe integration")
    def test_tahoe_generic_class(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = generic_signature(cache, 0x7ffb13969be8)
            nested_enum = generic_signature(cache, 0x7ffb13969c44)
            nested_struct = generic_signature(cache, 0x7ffb13969db8)
        self.assertEqual(result["header_address"], "0x7ffb13969c14")
        self.assertEqual((result["parameter_count"], result["requirement_count"],
                          result["key_argument_count"]), (1, 1, 2))
        self.assertEqual(result["parameters"][0]["kind"], "type")
        self.assertEqual(result["header_flags"], "0x0")
        self.assertIsNone(result["pack_shape"])
        self.assertTrue(result["parameters"][0]["key_argument"])
        self.assertEqual(result["requirements"][0]["kind"], "protocol")
        self.assertEqual(result["requirements"][0]["target_raw"], "0x2e579009")
        self.assertEqual(result["requirements"][0]["target"]["slot_address"],
                         "0x7ffb41ee2c38")
        self.assertEqual(result["requirements"][0]["target"]["address"],
                         "0x7ffb1396a6fc")
        self.assertEqual(result["requirements"][0]["target"]["validation"]["status"],
                         "validated_fixed_header")
        for item in (nested_enum, nested_struct):
            self.assertEqual((item["parameter_count"], item["requirement_count"],
                              item["key_argument_count"]), (1, 1, 2))
            self.assertEqual(item["requirements"][0]["kind"], "protocol")


if __name__ == "__main__":
    unittest.main()
