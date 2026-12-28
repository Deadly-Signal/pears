#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Synthetic and optional Tahoe tests for Objective-C header-info mapping."""

import os
import pathlib
import struct
import json
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
sys.path.insert(0, str(ROOT / "tests"))
from cache import CacheSet  # noqa: E402
from images import header_images  # noqa: E402
from methods import decode  # noqa: E402
from test_objc_methods import split_cache  # noqa: E402


def make_fixture(directory):
    path = split_cache(directory)
    data = bytearray(path.read_bytes())
    # Three image-text entries include two paths for one Mach-O address.
    struct.pack_into("<QQ", data, 0x88, 0x700, 3)
    paths = (b"/main\0", b"/main-alias\0", b"/sub\0")
    for index, (vm, offset, name) in enumerate(zip(
            (0x1000, 0x1000, 0x2000), (0x800, 0x820, 0x840), paths)):
        struct.pack_into("<16sQII", data, 0x700 + index * 32,
                         bytes(16), vm, 0x1000, offset)
        data[offset:offset + len(name)] = name
    struct.pack_into("<Q", data, 0x480 + 8, 0x900)
    struct.pack_into("<II", data, 0x900, 3, 24)
    for index, (header, info) in enumerate(((0x1000, 0x1600),
                                             (0x2000, 0x2600),
                                             (0x2500, 0x2700))):
        entry = 0x1908 + index * 24
        struct.pack_into("<qqq", data, 0x908 + index * 24,
                         header - entry, info - entry - 8, 0)
    path.write_bytes(data)
    return path


class HeaderImagesTests(unittest.TestCase):
    def test_join_by_address_aliases_and_unmatched(self):
        with tempfile.TemporaryDirectory() as directory:
            with CacheSet(str(make_fixture(directory))) as cache:
                images = header_images(cache)
        self.assertEqual(images[0], {"index": 0, "header_address": "0x1000",
                                     "image_info_address": "0x1600",
                                     "paths": ["/main", "/main-alias"]})
        self.assertEqual(images[1]["header_address"], "0x2000")
        self.assertEqual(images[1]["paths"], ["/sub"])
        self.assertEqual(images[2]["paths"], [])

    def test_invalid_stride(self):
        with tempfile.TemporaryDirectory() as directory:
            path = make_fixture(directory)
            data = bytearray(path.read_bytes())
            struct.pack_into("<I", data, 0x904, 8)
            path.write_bytes(data)
            with CacheSet(str(path)) as cache:
                with self.assertRaisesRegex(ValueError, "stride"):
                    header_images(cache)

    def test_unterminated_path(self):
        with tempfile.TemporaryDirectory() as directory:
            path = make_fixture(directory)
            data = bytearray(path.read_bytes())
            struct.pack_into("<I", data, 0x700 + 28, len(data) - 1)
            data[-1] = 65
            path.write_bytes(data)
            with CacheSet(str(path)) as cache:
                with self.assertRaisesRegex(ValueError, "unterminated"):
                    header_images(cache)

    def test_method_cli_resolves_image(self):
        with tempfile.TemporaryDirectory() as directory:
            path = make_fixture(directory)
            data = bytearray(path.read_bytes())
            raw, = struct.unpack_from("<Q", data, 0x288)
            struct.pack_into("<Q", data, 0x288, (raw & ~0xffff) | 1)
            path.write_bytes(data)
            output = subprocess.check_output([
                sys.executable, str(ROOT / "tools/objc-list/methods.py"),
                str(path), "--pointer", "0x1281", "--resolve-images",
            ])
            item = json.loads(output)["lists"][0]
            self.assertEqual(item["image"]["paths"], ["/sub"])

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE"),
                         "set OBJC_TEST_CACHE for Tahoe integration")
    def test_tahoe_image_indices(self):
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            images = header_images(cache)
            self.assertEqual(len(images), 3144)
            self.assertTrue(all(item["paths"] for item in images))
            self.assertEqual(images[21]["header_address"], "0x7ff806d8d000")
            self.assertEqual(images[21]["paths"],
                             ["/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit"])
            self.assertTrue(images[359]["header_address"].startswith("0x7ff9"))
            self.assertIn("InternetAccounts.framework", images[359]["paths"][0])
            targets = decode(cache, 0x7ff826b8b499)["lists"]
            self.assertEqual(images[targets[-1]["image_index"]]["paths"], images[21]["paths"])


if __name__ == "__main__":
    unittest.main()
