# SPDX-License-Identifier: MIT
"""Static reference slot and Tahoe resolution checks."""

from collections import Counter
import os
import json
import struct
from pathlib import Path
import sys
import unittest
from unittest.mock import Mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools/objc-list"))
from cache import CacheSet
from macho import MachO
from objc_references import references
from number_literals import numbers
from collection_literals import collections_in_image
from stub_survey import cache_sections, image_paths


class ReferenceTests(unittest.TestCase):
    def test_collection_bounds_and_null_slots(self):
        image = Mock()
        image.sections = {("__DATA", "__objc_arrayobj"): (16, 48),
                          ("__DATA", "__objc_arraydata"): (80, 16)}
        image.read.side_effect = [struct.pack("<QQQ", 64, 2, 80),
                                  struct.pack("<QQ", 0, 128),
                                  struct.pack("<QQQ", 64, 3, 80)]
        cache = Mock()
        cache.pointer.side_effect = [256, 512]
        cache.string.return_value = "NSConstantArray"
        valid, invalid = collections_in_image(image, cache)
        self.assertEqual(valid["objects"], [None, "0x80"])
        self.assertIn("range", invalid["error"])

    def test_constant_storage_and_bad_class(self):
        image = Mock()
        image.sections = {("__DATA", "__objc_floatobj"): (16, 32)}
        image.read.side_effect = [struct.pack("<QI4x", isa, 0x7fc00001) for isa in (64, 0)]
        cache = Mock()
        cache.pointer.side_effect = [256, 512]
        cache.string.return_value = "NSConstantFloatNumber"
        rows = list(numbers(image, cache))
        json.dumps(rows, allow_nan=False)
        self.assertEqual(rows[0]["value"], "nan")
        self.assertIn("0100c07f", rows[0]["raw_hex"])
        self.assertIn("error", rows[1])
        image.sections = {("__DATA", "__objc_intobj"): (16, 23)}
        with self.assertRaisesRegex(ValueError, "size"):
            list(numbers(image, cache))

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IM_IMAGE"),
                         "set Tahoe cache and IMFoundation image")
    def test_class_reference_and_section_survey(self):
        image = MachO(Path(os.environ["OBJC_TEST_IM_IMAGE"]).read_bytes())
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            counts = Counter(name for header in image_paths(cache)
                             for _, name, _, _ in cache_sections(cache, header))
            rows = [r for r in references(image, cache) if r["reference_kind"] == "class"]
        self.assertEqual(counts[b"__objc_classrefs"], 52)
        self.assertEqual(counts[b"__objc_intobj"], 1115)
        self.assertEqual([(r["slot_address"], r["name"]) for r in rows],
                         [("0x7ff842295860", "NSException")])

    def test_duplicates_null_and_bad_target(self):
        image = Mock()
        image.sections = {("__DATA", "__objc_classrefs"): (16, 32)}
        image.unpack.side_effect = [(64,), (64,), (0,), (128,)]
        cache = Mock()
        cache.pointer.side_effect = {96: 259, 280: 512, 160: 0}.__getitem__
        cache.string.return_value = "Thing"
        rows = list(references(image, cache))
        self.assertEqual([r["slot_address"] for r in rows], ["0x10", "0x18", "0x20", "0x28"])
        self.assertEqual([r["name"] for r in rows], ["Thing", "Thing", None, None])
        self.assertIsNone(rows[2]["address"])
        self.assertIn("null class data", rows[3]["error"])

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and AppKit image")
    def test_appkit(self):
        image = MachO(Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        counts = Counter()
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            collections = list(collections_in_image(image, cache))
            self.assertEqual(Counter(r["class_name"] for r in collections),
                             {"NSConstantArray": 286, "NSConstantDictionary": 50})
            for row in collections:
                self.assertNotIn("error", row)
                self.assertEqual(len(row["objects"]), row["count"])
                if row["class_name"] == "NSConstantDictionary":
                    self.assertEqual(len(row["keys"]), row["count"])
            literals = list(numbers(image, cache))
            self.assertEqual(Counter(r["class_name"] for r in literals),
                             {"NSConstantIntegerNumber": 483, "NSConstantDoubleNumber": 65,
                              "NSConstantFloatNumber": 2})
            self.assertEqual((literals[0]["encoding"], literals[0]["signed_storage"]), ("I", 3))
            self.assertTrue(any(r.get("value") == "nan" for r in literals))
            json.dumps(literals, allow_nan=False)
            for row in references(image, cache):
                self.assertTrue(row["name"], row)
                counts[row["reference_kind"]] += 1
        self.assertEqual(counts, {"selector": 41601, "protocol": 232, "super": 2037})


if __name__ == "__main__":
    unittest.main()
