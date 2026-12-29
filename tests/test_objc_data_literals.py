# SPDX-License-Identifier: MIT
"""Cross-check rebased literal records against Tahoe cache storage."""

import os
from pathlib import Path
import struct
import sys
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools/objc-list"))
from cache import CacheSet
from data_literals import data_literals
from macho import MachO


class LiteralTests(unittest.TestCase):
    def test_bounds_and_class(self):
        image = Mock()
        image.sections = {("__DATA", "__objc_dataobj"): (16, 72),
                          ("__TEXT", "__objc_databytes"): (128, 3)}
        image.read.side_effect = [struct.pack("<QQQ", 1, 3, 128), b"a\0b",
                                  struct.pack("<QQQ", 1, 3, 129),
                                  struct.pack("<QQQ", 2, 0, 0)]
        with patch("data_literals.class_reference", side_effect=[
                {"name": "NSConstantData"}, {"name": "Other"}]):
            cache = Mock()
            cache.read.return_value = b"a\0b"
            good, overrun, wrong = data_literals(image, cache)
        self.assertEqual(good["bytes_hex"], "610062")
        self.assertIn("range", overrun["error"])
        self.assertIn("expected", wrong["error"])
        image.sections = {("__DATA", "__objc_dateobj"): (0, 15)}
        with self.assertRaisesRegex(ValueError, "size"):
            list(data_literals(image, None))

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_LITERAL_DIR"),
                         "set cache and extracted literal fixture directory")
    def test_tahoe_payloads(self):
        root = Path(os.environ["OBJC_TEST_LITERAL_DIR"])
        dates = []
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            for name, count in (("CoreText", 30), ("CoreVideo", 102), ("ProactiveSupport", 1),
                                ("libXTFontStaticRegistryData.dylib", 518)):
                image = MachO((root / name).read_bytes())
                rows = list(data_literals(image, cache))
                self.assertEqual(sum("bytes_hex" in r for r in rows), count)
                for row in rows:
                    self.assertNotIn("error", row)
                    address = int(row["address"], 16)
                    self.assertEqual(cache.pointer(address), int(row["isa_address"], 16))
                    if "time_interval" in row:
                        dates.append(row["time_interval"])
                        self.assertEqual(cache.unpack("<d", address + 8)[0], dates[-1])
                        continue
                    pointer = cache.pointer(address + 16)
                    self.assertEqual(hex(pointer), row["bytes_address"])
                    length, = cache.unpack("<Q", address + 8)
                    self.assertEqual(length, row["length"])
                    original = cache.read(pointer, length) if length else b""
                    self.assertEqual(row.get("cache_bytes_hex", row["bytes_hex"]), original.hex())
                    if "cache_bytes_hex" in row:
                        self.assertEqual(name, "CoreVideo")
                        self.assertEqual(length, 24)
                        rebased = bytearray(original)
                        struct.pack_into("<Q", rebased, 8, cache.pointer(pointer + 8))
                        self.assertEqual(row["bytes_hex"], rebased.hex())
        self.assertEqual(dates, [793933867.0])
