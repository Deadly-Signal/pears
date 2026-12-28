#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Host-only tests for cache relative list-of-lists decoding."""

import importlib.util
import io
import pathlib
import struct
import unittest

path = pathlib.Path(__file__).resolve().parents[1] / "tools/objc-list/inspect.py"
spec = importlib.util.spec_from_file_location("objc_list", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def fixture():
    data = bytearray(0x100)
    data[:16] = b"dyld_v1  x86_64\0"
    struct.pack_into("<II", data, 16, 0x20, 1)
    struct.pack_into("<QQQII", data, 0x20, 0x1000, len(data), 0, 5, 5)
    struct.pack_into("<II", data, 0x60, 8, 2)
    struct.pack_into("<Q", data, 0x68, (0x20 << 16) | 3)
    struct.pack_into("<Q", data, 0x70, (((1 << 48) - 0x30) << 16) | 7)
    return data


class ListTests(unittest.TestCase):
    def test_signed_offsets_and_indices(self):
        result = module.inspect(io.BytesIO(fixture()), 0x1061)
        self.assertEqual([item["list_address"] for item in result["entries"]],
                         ["0x1088", "0x1040"])
        self.assertEqual([item["image_index"] for item in result["entries"]], [3, 7])

    def test_untagged_pointer(self):
        with self.assertRaises(ValueError):
            module.inspect(io.BytesIO(fixture()), 0x1060)

    def test_truncated_entries(self):
        data = fixture()
        struct.pack_into("<I", data, 0x64, 0xffffffff)
        with self.assertRaises(ValueError):
            module.inspect(io.BytesIO(data), 0x1061)

    def test_bad_entry_size(self):
        data = fixture()
        struct.pack_into("<I", data, 0x60, 12)
        with self.assertRaises(ValueError):
            module.inspect(io.BytesIO(data), 0x1061)


if __name__ == "__main__":
    unittest.main()
