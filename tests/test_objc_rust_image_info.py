# SPDX-License-Identifier: MIT
"""Compare image-info survey records with an independent section reader."""
import json
import os
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import image_paths
from stub_survey import cache_sections


@unittest.skipUnless(BIN.exists() and os.getenv("OBJC_TEST_CACHE"), "requires cache and Rust binary")
class ImageInfoTests(unittest.TestCase):
    def test_cache_survey(self):
        path = os.environ["OBJC_TEST_CACHE"]
        actual = json.loads(subprocess.check_output([BIN, "image-info-survey", path]))
        expected = []
        with CacheSet(path) as cache:
            for header, names in image_paths(cache).items():
                for segment, name, address, size in cache_sections(cache, header):
                    if not segment.startswith(b"__DATA") or name != b"__objc_imageinfo":
                        continue
                    self.assertGreaterEqual(size, 8)
                    version, flags = cache.unpack("<II", address)
                    row = {"image_address": hex(header), "paths": names, "address": hex(address),
                           "version": version, "flags": flags,
                           "swift_unstable_version": (flags >> 8) & 255,
                           "swift_stable_version": flags >> 16}
                    for bit, label in enumerate(("dyld_categories_optimized", "supports_gc",
                                                 "requires_gc", "optimized_by_dyld",
                                                 "signed_class_ro", "is_simulated",
                                                 "has_category_class_properties",
                                                 "optimized_by_dyld_closure")):
                        row[label] = bool(flags & (1 << bit))
                    expected.append(row)
        self.assertEqual(actual, expected)
        if os.getenv("OBJC_TEST_IMAGE"):
            extracted = json.loads(subprocess.check_output([BIN, "image-info", os.environ["OBJC_TEST_IMAGE"]]))
            cached = next(row for row in actual if any(name.endswith("/AppKit") for name in row["paths"]))
            self.assertEqual(extracted, {k: v for k, v in cached.items() if k not in ("paths", "image_address")})
