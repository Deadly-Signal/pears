#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Tests for bounded Swift symbolic mangled-name byte scanning."""

import os
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from macho import MachO  # noqa: E402
from swift_symbolic import scan_symbolic_name, validate_context_references  # noqa: E402


class Memory:
    def __init__(self, data, base=0x1000):
        self.data, self.base = data, base

    def read(self, address, size):
        start = address - self.base
        if start < 0 or size < 0 or start + size > len(self.data):
            raise ValueError("unmapped")
        return self.data[start:start + size]

    def unpack(self, fmt, address):
        return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))

    def pointer(self, address):
        return self.unpack("<Q", address)[0]


class SymbolicTests(unittest.TestCase):
    def test_embedded_zero_multiple_references_and_padding(self):
        data = b"A\x01\x04\x00\x00\x00\xff\x02\xf0\xff\xff\xffZ\x00ignored"
        result = scan_symbolic_name(Memory(data), 0x1000, len(data))
        self.assertEqual(result["status"], "terminated")
        self.assertEqual(result["raw"], data[:13])
        first, second = result["references"]
        self.assertEqual(first["payload_address"], "0x1002")
        self.assertEqual(first["address"], "0x1006")
        self.assertEqual(second["address"], "0xff8")
        self.assertEqual(second["status"], "slot_address_computed")

    def test_all_marker_widths_and_unknown(self):
        for marker in range(1, 32):
            for width in (4, 8):
                size = 4 if marker <= 23 else width
                data = bytes([marker]) + bytes(size) + b"\0"
                result = scan_symbolic_name(Memory(data), 0x1000, len(data), width)
                self.assertEqual(result["status"], "terminated")
                self.assertEqual(result["references"][0]["payload_size"], size)
                self.assertEqual(result["references"][0]["payload"], bytes(size))
                if marker >= 24:
                    self.assertEqual(result["references"][0]["status"],
                                     "absolute_payload_uninterpreted")

    def test_boundaries_and_mapping_failures(self):
        data = b"X\x01\x00\x00\x00\x00Y\0"
        for limit in range(2, 6):
            result = scan_symbolic_name(Memory(data), 0x1000, limit)
            self.assertEqual(result["status"], "truncated")
            self.assertEqual(result["raw"], data[:limit])
            self.assertEqual(result["references"][0]["status"], "truncated")
        self.assertEqual(scan_symbolic_name(Memory(data), 0x1000, 0)["status"], "limit")
        self.assertEqual(scan_symbolic_name(Memory(data), 0x1000, 7)["status"], "limit")
        result = scan_symbolic_name(Memory(data[:4]), 0x1000, 8)
        self.assertEqual(result["status"], "unmapped")
        self.assertEqual(result["references"][0]["payload"], b"\0\0")
        self.assertEqual(scan_symbolic_name(Memory(b""), 0x1000, 1)["status"], "unmapped")

    def test_invalid_range_and_target(self):
        for address, bound, width in ((-1, 1, 8), (0, -1, 8),
                                      ((1 << 64) - 1, 2, 8), (0, 1, 16)):
            with self.assertRaises(ValueError):
                scan_symbolic_name(Memory(b""), address, bound, width)
        result = scan_symbolic_name(Memory(b"\x01\x00\x00\x00\x80\0", 0), 0, 6)
        self.assertEqual(result["references"][0]["status"], "invalid_address")

    def test_context_header_validation(self):
        data = bytearray(0x80)
        data[0:6] = b"\x01\x1f\x00\x00\x00\0"
        struct.pack_into("<Ii", data, 0x20, 17, 0)
        cache = Memory(data)
        result = validate_context_references(cache, scan_symbolic_name(cache, 0x1000, 6))
        self.assertEqual(result["references"][0]["validation"]["status"],
                         "validated_context_header")
        self.assertEqual(result["references"][0]["validation"]["kind"], "struct")
        struct.pack_into("<I", data, 0x20, 0x111)
        result = validate_context_references(cache, scan_symbolic_name(cache, 0x1000, 6))
        self.assertEqual(result["references"][0]["validation"]["status"],
                         "unknown_descriptor_version")
        struct.pack_into("<I", data, 0x20, 0x1f)
        result = validate_context_references(cache, scan_symbolic_name(cache, 0x1000, 6))
        self.assertEqual(result["references"][0]["validation"]["status"],
                         "unknown_context_kind")
        data[0] = 2
        struct.pack_into("<Q", data, 0x20, 0)
        result = validate_context_references(cache, scan_symbolic_name(cache, 0x1000, 6))
        self.assertEqual(result["references"][0]["validation"]["status"],
                         "null_indirect_pointer")

    def test_groupactivities_supplied_bytes(self):
        address = 0x7ffb1395ff9a
        data = bytes.fromhex("02bd38732c0001e7a6000000247337436f6d62696e653950")
        memory = Memory(data, address)
        first = scan_symbolic_name(memory, address, len(data))
        self.assertEqual(first["status"], "terminated")
        self.assertEqual(first["raw"], data[:5])
        self.assertEqual(first["references"][0]["payload"], bytes.fromhex("bd38732c"))
        second = scan_symbolic_name(memory, address + 6, len(data) - 6)
        self.assertEqual(second["status"], "terminated")
        self.assertEqual(second["raw"], data[6:11])
        self.assertEqual(second["references"][0]["payload"], bytes.fromhex("e7a60000"))

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE"), "set OBJC_TEST_CACHE for Tahoe")
    def test_tahoe_groupactivities_subject(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = scan_symbolic_name(cache, 0x7ffb1395e698, 256)
        self.assertEqual(result["status"], "terminated")
        self.assertTrue(result["raw"])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE"), "set OBJC_TEST_CACHE for Tahoe")
    def test_tahoe_groupactivities_same_type_target(self):
        address = 0x7ffb1395ff9a
        expected = bytes.fromhex("02bd38732c0001e7a6000000247337436f6d62696e653950")
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            self.assertEqual(cache.read(address, len(expected)), expected)
            first = scan_symbolic_name(cache, address, 24)
            second = validate_context_references(cache, scan_symbolic_name(cache, address + 6, 18))
        self.assertEqual((first["status"], first["raw"]), ("terminated", expected[:5]))
        self.assertEqual((second["status"], second["raw"]), ("terminated", expected[6:11]))
        self.assertEqual(second["references"][0]["payload"], bytes.fromhex("e7a60000"))
        self.assertEqual(second["references"][0]["validation"]["descriptor_address"],
                         "0x7ffb1396a688")
        self.assertEqual(second["references"][0]["validation"]["kind"], "struct")
        self.assertEqual(second["references"][0]["validation"]["status"],
                         "validated_context_header")

    @unittest.skipUnless(os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_GROUP_IMAGE for extracted GroupActivities")
    def test_extracted_groupactivities_symbolic_descriptor(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        result = validate_context_references(
            image, scan_symbolic_name(image, 0x7ffb1395ffa0, 18))
        self.assertEqual(result["status"], "terminated")
        self.assertEqual(result["raw"].hex(), "01e7a60000")
        self.assertEqual(result["references"][0]["validation"], {
            "descriptor_address": "0x7ffb1396a688", "flags": "0x1000d1",
            "status": "validated_context_header", "kind": "struct"})


if __name__ == "__main__":
    unittest.main()
