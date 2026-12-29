# SPDX-License-Identifier: MIT
"""Exercise historical message refs and zero-length runtime markers."""
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_rust_methods import BIN


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class LegacyMetadataTests(unittest.TestCase):
    def test_records_markers_and_bounds(self):
        data = bytearray(0x400)
        struct.pack_into("<I", data, 0, 0xfeedfacf)
        struct.pack_into("<II", data, 16, 1, 312)
        struct.pack_into("<II16sQQQQiiII", data, 32, 0x19, 312, b"__DATA",
                         0x1000, len(data), 0, len(data), 3, 3, 3, 0)
        for index, (name, address, size) in enumerate((
                (b"__objc_msgrefs", 0x1200, 32),
                (b"__objc_rawisa", 0x1220, 0),
                (b"__objc_fork_ok", 0x1220, 1))):
            struct.pack_into("<16s16sQQ", data, 104 + 80 * index, name, b"__DATA", address, size)
        struct.pack_into("<4Q", data, 0x200, 0x1234, 0x1250, 0, 0x5000)
        data[0x250:0x256] = b"alloc\0"
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "image"
            path.write_bytes(data)
            result = json.loads(subprocess.check_output([BIN, "legacy-metadata", path]))
            self.assertEqual(result["message_references"], [
                {"slot_address": "0x1200", "messenger": "0x1234", "selector": "0x1250",
                 "selector_name": "alloc"},
                {"slot_address": "0x1210", "messenger": "0x0", "selector": "0x5000",
                 "selector_name": None},
            ])
            self.assertEqual([row["section"] for row in result["markers"]],
                             ["__DATA,__objc_rawisa", "__DATA,__objc_fork_ok"])
            struct.pack_into("<Q", data, 144, 31)
            path.write_bytes(data)
            failure = subprocess.run([BIN, "legacy-metadata", path], capture_output=True)
            self.assertNotEqual(failure.returncode, 0)
            self.assertIn(b"invalid __objc_msgrefs", failure.stderr)
