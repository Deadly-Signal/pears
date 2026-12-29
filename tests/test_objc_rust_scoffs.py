# SPDX-License-Identifier: MIT
"""Symbol-driven version-4 scoffs layout and section-bound checks."""
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_rust_methods import BIN, CacheSet


def fixture():
    data = bytearray(0x300)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 2, 176)
    struct.pack_into("<II16sQQQQiiII", data, 32, 0x19, 152, b"__DATA_CONST",
                     0x1000, len(data), 0, len(data), 3, 3, 1, 0)
    struct.pack_into("<16s16sQQ", data, 104, b"__objc_scoffs", b"__DATA_CONST", 0x1100, 0x50)
    struct.pack_into("<IIIIII", data, 184, 2, 24, 0x200, 2, 0x220, 64)
    names = b"\0_objc_opt_preopt_caches_version\0_objc_opt_offsets\0"
    data[0x220:0x220 + len(names)] = names
    struct.pack_into("<IBBHQ", data, 0x200, 1, 0xf, 1, 0, 0x1104)
    struct.pack_into("<IBBHQ", data, 0x210, names.index(b"_objc_opt_offsets"), 0xf, 1, 0, 0x1120)
    struct.pack_into("<I", data, 0x104, 4)
    struct.pack_into("<4Q", data, 0x120, 0x123, 0x456, 0x789, 0xabc)
    return data


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class ScoffsTests(unittest.TestCase):
    def test_symbol_locations_and_bounds(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "libobjc"
            data = fixture()
            path.write_bytes(data)
            result = json.loads(subprocess.check_output([BIN, "objc-scoffs", path]))
            self.assertEqual(result["version"], 4)
            self.assertEqual(result["offsets_address"], "0x1120")
            self.assertEqual([x["address"] for x in result["entries"]],
                             ["0x123", "0x456", "0x789", "0xabc"])
            struct.pack_into("<Q", data, 0x218, 0x1140)
            path.write_bytes(data)
            failure = subprocess.run([BIN, "objc-scoffs", path], capture_output=True)
            self.assertNotEqual(failure.returncode, 0)
            self.assertIn(b"outside section", failure.stderr)

    @unittest.skipUnless(os.getenv("OBJC_TEST_LIBOBJC") and os.getenv("OBJC_TEST_CACHE"),
                         "set extracted libobjc and Tahoe cache")
    def test_tahoe_against_raw_cache(self):
        result = json.loads(subprocess.check_output([BIN, "objc-scoffs", os.environ["OBJC_TEST_LIBOBJC"]]))
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            self.assertEqual(result["version"], cache.unpack("<I", int(result["version_address"], 16))[0])
            for entry in result["entries"]:
                self.assertEqual(entry["address"], hex(cache.pointer(int(entry["slot_address"], 16))))
        self.assertEqual(result["version"], 4)
        self.assertEqual(result["offsets_address"], "0x7ff840059c50")
