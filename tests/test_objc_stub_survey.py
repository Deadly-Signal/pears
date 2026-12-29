#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Synthetic and optional Tahoe cache-wide stub-context survey tests."""

import os
import pathlib
import struct
import sys
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet  # noqa: E402
from stub_survey import stub_slots, survey  # noqa: E402


class Memory:
    def __init__(self):
        self.data = bytearray(0x500)
        struct.pack_into("<IiiIIIII", self.data, 0x20, 0xfeedfacf, 0, 0, 0,
                         1, 152, 0, 0)
        struct.pack_into("<II", self.data, 0x40, 0x19, 152)
        struct.pack_into("<I", self.data, 0x40 + 64, 1)
        self.data[0x88:0x97] = b"__objc_stublist"
        self.data[0x98:0x9e] = b"__DATA"
        struct.pack_into("<QQ", self.data, 0x40 + 72 + 32, 0x200, 16)
        struct.pack_into("<QQ", self.data, 0x200, 0x280, 0x2a0)
        struct.pack_into("<QQ", self.data, 0x280, 1, 0x300)
        struct.pack_into("<QQ", self.data, 0x2a0, 1, 0x310)

    def read(self, address, size):
        if address < 0 or size < 0 or address + size > len(self.data):
            raise ValueError("unmapped")
        return self.data[address:address + size]

    def unpack(self, fmt, address):
        return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))

    def pointer(self, address):
        return self.unpack("<Q", address)[0]


class SurveyTests(unittest.TestCase):
    def test_slots_and_context_states(self):
        cache = Memory()
        self.assertEqual(stub_slots(cache, 0x20), [0x200, 0x208])
        with patch("stub_survey.image_paths", return_value={0x20: ["/fixture"]}), \
             patch("stub_survey.descriptor_details", side_effect=[
                 {"context_status": "nominal"},
                 {"context_status": "non_nominal", "context_chain": {"contexts": []}}]):
            result = survey(cache)
        self.assertEqual(result["counts"], {"images_with_stub_lists": 1,
                                             "entries": 2, "nominal": 1,
                                             "non_nominal": 1})
        self.assertEqual(result["findings"][0]["slot"], "0x208")
        self.assertEqual(result["findings"][0]["stub"], "0x2a0")
        self.assertEqual(result["errors"], [])

    def test_malformed_section_and_null_entry(self):
        cache = Memory()
        struct.pack_into("<Q", cache.data, 0x40 + 72 + 40, 7)
        with self.assertRaisesRegex(ValueError, "section size"):
            stub_slots(cache, 0x20)
        struct.pack_into("<Q", cache.data, 0x40 + 72 + 40, 16)
        struct.pack_into("<Q", cache.data, 0x200, 0)
        with patch("stub_survey.image_paths", return_value={0x20: ["/fixture"]}), \
             patch("stub_survey.descriptor_details", return_value=None):
            result = survey(cache)
        self.assertIn("null stub", result["errors"][0]["error"])
        self.assertEqual(result["counts"]["unrecognized"], 1)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE"),
                         "set OBJC_TEST_CACHE for Tahoe integration")
    def test_tahoe_cache_non_nominal_shapes(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            result = survey(cache)
        self.assertEqual(result["errors"], [])
        self.assertEqual(result["counts"], {"images_with_stub_lists": 87,
                                             "entries": 313, "nominal": 286,
                                             "non_nominal": 27})
        findings = {item["stub"]: item for item in result["findings"]}
        for stub, kinds in (
                ("0x7ff94415df08", ["module", "extension", "class"]),
                ("0x7ffe44edab18", ["module", "class", "anonymous", "anonymous", "class"]),
                ("0x7ffe45121a50", ["module", "anonymous", "struct", "class", "class"])):
            chain = findings[stub]["descriptor_details"]["context_chain"]
            self.assertEqual([part["kind"] for part in chain["contexts"]], kinds)
            self.assertIsNone(chain["qualified_name"])
        ext = findings["0x7ff94415df08"]["descriptor_details"]["context_chain"]["contexts"][1]
        self.assertEqual(ext["extended_context"]["raw_hex"], "024de53a28")


if __name__ == "__main__":
    unittest.main()
