# SPDX-License-Identifier: MIT
"""Synthetic Mach-O duplicate-class section integration test."""
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_rust_methods import BIN


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class DuplicateClassTests(unittest.TestCase):
    def test_records_and_truncation(self):
        data = bytearray(0x300)
        struct.pack_into("<I", data, 0, 0xfeedfacf)
        struct.pack_into("<II", data, 16, 1, 152)
        struct.pack_into("<II16sQQQQiiII", data, 32, 0x19, 152, b"__DATA",
                         0x1000, len(data), 0, len(data), 3, 3, 1, 0)
        struct.pack_into("<16s16sQQ", data, 104, b"__objc_dupclass", b"__DATA", 0x1100, 24)
        struct.pack_into("<3Q", data, 0x100, 0x1180, 0x11c8, 0)
        struct.pack_into("<II64s", data, 0x180, 0, 1, b"SampleClass")
        struct.pack_into("<II64s", data, 0x1c8, 2, 0x80, b"Z" * 64)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "image"
            path.write_bytes(data)
            rows = json.loads(subprocess.check_output([BIN, "duplicate-classes", path]))
            self.assertEqual(rows[0]["entries"], [
                {"slot_address": "0x1100", "target": "0x1180",
                 "record": {"address": "0x1180", "version": 0, "flags": 1,
                            "name": "SampleClass", "name_terminated": True}},
                {"slot_address": "0x1108", "target": "0x11c8",
                 "record": {"address": "0x11c8", "version": 2, "flags": 128,
                            "name": "Z" * 64, "name_terminated": False}},
                {"slot_address": "0x1110", "target": "0x0", "record": None},
            ])
            struct.pack_into("<Q", data, 0x108, 0x5000)
            path.write_bytes(data)
            self.assertIn(b"unmapped image address", subprocess.run(
                [BIN, "duplicate-classes", path], capture_output=True).stderr)
            struct.pack_into("<Q", data, 0x108, 0x11c8)
            struct.pack_into("<Q", data, 144, 23)
            path.write_bytes(data)
            self.assertNotEqual(subprocess.run([BIN, "duplicate-classes", path],
                                               capture_output=True).returncode, 0)
