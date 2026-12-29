# SPDX-License-Identifier: MIT
"""Static reference slot and Tahoe resolution checks."""

from collections import Counter
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import Mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools/objc-list"))
from cache import CacheSet
from macho import MachO
from objc_references import references


class ReferenceTests(unittest.TestCase):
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
            for row in references(image, cache):
                self.assertTrue(row["name"], row)
                counts[row["reference_kind"]] += 1
        self.assertEqual(counts, {"selector": 41601, "protocol": 232, "super": 2037})


if __name__ == "__main__":
    unittest.main()
