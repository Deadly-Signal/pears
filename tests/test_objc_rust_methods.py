# SPDX-License-Identifier: MIT
"""Parity checks for Rust cache-aware method-list decoding."""
import json
import os
from pathlib import Path
import subprocess
import struct
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from cache import CacheSet
from inventory import inventory
from macho import MachO
from methods import decode

BIN = ROOT / "tools/objc-list-rs/target/release/objc-list"


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class MethodParityTests(unittest.TestCase):
    def compare(self, path, pointers):
        with CacheSet(path) as cache:
            expected = [decode(cache, pointer) for pointer in pointers]
        actual = subprocess.check_output(
            [BIN, "methods-many", path, *map(hex, pointers)])
        self.assertEqual(json.loads(actual), expected)

    def synthetic_cache(self, types=b"v@:", selector=b"go"):
        data = bytearray(4096)
        data[:7] = b"dyld_v1"
        struct.pack_into("<II", data, 16, 0x228, 1)
        struct.pack_into("<Q", data, 0xe0, 0x1000)
        struct.pack_into("<QQ", data, 0x1d0, 0x248, 56)
        struct.pack_into("<QQQ", data, 0x228, 0x1000, len(data), 0)
        struct.pack_into("<I", data, 0x248, 1)
        struct.pack_into("<Q", data, 0x248 + 48, 0x400)
        data[0x400:0x400 + len(selector) + 1] = selector + b"\0"
        type_address = 0
        if types is not None:
            type_address = 0x400 + len(selector) + 1
            data[type_address:type_address + len(types) + 1] = types + b"\0"
        # A slide chain fixes the first selector pointer in the wide list.
        struct.pack_into("<II", data, 0x138, 0x280, 1)
        struct.pack_into("<QQQQQ", data, 0x280, 0x1000, len(data), 0, 0x2c0, 42)
        struct.pack_into("<IIIIIIQQH", data, 0x2c0, 2, 4096, 40, 1, 42, 0,
                         0xc000000000000000, 0x1000, 0x508 // 4)
        struct.pack_into("<IIQQQ", data, 0x500, 24, 1, 0x400,
                         type_address + 0x1000 if type_address else 0, 0x1700)
        struct.pack_into("<IIiii", data, 0x540, 0xe000000c, 1, 0, len(selector) + 1, -16)
        struct.pack_into("<II", data, 0x580, 0x80000000, 0)
        struct.pack_into("<IIQ", data, 0x600, 8, 1,
                         (((0x1500 - 0x1608) & ((1 << 48) - 1)) << 16) | 7)
        return data

    def test_synthetic_method_lists(self):
        # Exercise nested aggregate/block/pointer grammar, signed offsets,
        # malformed and truncated encodings, omitted return types, and UTF-8
        # character spans through the exact JSON emitted by methods-many.
        cases = (
            (b"v@:", b"go"),
            ('r^{Thing="nomé"@"Chaîne<P>"i[3d]}24@0:8@?<v@?i>16'.encode(), "méthode".encode()),
            (b"v24@0:8i+-4", b"offset"),
            (b"^{Opaque}18446744073709551616@0:8", b"opaque"),
            (b"v24@0:8(Variant=ib3)16", b"union"),
            (b'{vector<id>="__begin_"^@"__end_"^@""{?="__cap_"^@}}16@0:8', b"vector"),
            (b'v24@0:8(Union="a"r^^@"b"@"Class<P>""c"@"Last")16', b"labels"),
            (b'{Pair="first"@"second"i}16@0:8', b"bare-id"),
            (b"v32@0:8^ 16@24", b"opaque-pointee"),
            (b"{Payload=f  [4 ]i}16@0:8", b"opaque-members"),
            (b"v24@0:8@?<vi>16", b"bad-block"),
            (b"v24@0:8[3ii]16", b"extra-element"),
            (b"v24@0:8@\"C<Bad\"16", b"bad-protocol"),
            (b"v16@0:8[3i", b"truncated"),
            (b"v16@0:8[3", b"truncated-element"),
            (b"v24@0:8[3]16", b"missing-element"),
            (b"v16@0:8{Pair=i", b"record"),
            (b"v16@0:8?", b"unknown"),
            (b'v24@0:8@"A\xff' + "\U000f0080".encode() + b'"16', b"go\x80\xe2\x82"),
            (b"v24@0:8\xff16", b"invalid-type-byte"),
            (b"24@0:8", b"missing-return"),
            (None, b"no-type"),
        )
        for types, selector in cases:
            with self.subTest(types=types):
                data = self.synthetic_cache(types, selector)
                with tempfile.NamedTemporaryFile() as fixture:
                    fixture.write(data)
                    fixture.flush()
                    self.compare(fixture.name, [0, 0x1500, 0x1540, 0x1580, 0x1601])

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and extracted AppKit image")
    def test_appkit_method_lists(self):
        cache_path = os.environ["OBJC_TEST_CACHE"]
        image = MachO(Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        classes = {c["name"]: c for c in inventory(image)["classes"]}
        self.compare(cache_path, [
            int(classes[name]["methods_address"], 16)
            for name in ("NSApplication", "NSColor", "NSButton")
        ])
        pointer = classes["NSColor"]["methods_address"]
        expected = json.loads(subprocess.check_output([
            sys.executable, ROOT / "tools/objc-list/methods.py", cache_path, "--pointer", pointer,
            "--resolve-images",
        ]))
        self.assertTrue(any(group.get("image") for group in expected["lists"]))
        result = subprocess.check_output([BIN, "methods", cache_path, pointer, "--resolve-images"])
        self.assertEqual(json.loads(result), expected)
        result = subprocess.check_output([
            BIN, "methods-many", cache_path, "--resolve-images", pointer, pointer,
        ])
        self.assertEqual(json.loads(result), [expected, expected])


if __name__ == "__main__":
    unittest.main()
