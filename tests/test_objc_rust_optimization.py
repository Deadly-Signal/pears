# SPDX-License-Identifier: MIT
"""Verify optimization lookup records against raw cache bytes."""
from collections import Counter
import json
import os
from pathlib import Path
import struct
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import header_images
from inventory import inventory
from macho import MachO
from stub_survey import cache_sections


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class OptimizationTests(unittest.TestCase):
    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and extracted AppKit image")
    def test_tahoe_tables(self):
        path = os.environ["OBJC_TEST_CACHE"]
        image = MachO(Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        application = next(row for row in inventory(image)["classes"]
                           if row["name"] == "NSApplication")
        counts = Counter()
        tables = {}
        found = set()
        with CacheSet(path) as cache, subprocess.Popen(
                [BIN, "objc-optimization", path], stdout=subprocess.PIPE) as child:
            images = header_images(cache)
            header = json.loads(next(child.stdout))
            base = struct.unpack_from("<Q", cache.header, 0xe0)[0]
            offset, size = struct.unpack_from("<QQ", cache.header, 0x1d0)
            version, flags, *offsets = struct.unpack(
                "<II8Q", cache._read_file(cache.main, offset, size))
            self.assertEqual((header["version"], header["flags"]), (version, flags))
            self.assertEqual(header["relative_method_selector_size"], offsets[6])
            self.assertEqual(header["relative_method_types_size"], offsets[7])
            libobjc = next(int(image["header_address"], 16) for image in images
                           if "/usr/lib/libobjc.A.dylib" in image["paths"])
            legacy = next(address for _, name, address, _ in cache_sections(cache, libobjc)
                          if name == b"__objc_opt_ro")
            legacy_version, legacy_flags, *relative = cache.unpack("<II8iq", legacy)
            self.assertEqual((legacy_version, legacy_flags), (16, flags))
            self.assertEqual([legacy + relative[i] for i in (1, 4, 0, 6, 7, 8)],
                             [base + offset for offset in offsets[:6]])
            for row in map(json.loads, child.stdout):
                name = row["table"]
                if row["kind"] == "optimization_table":
                    tables[name] = row
                    field = ("selector", "class", "protocol").index(name)
                    self.assertEqual(int(row["address"], 16), base + offsets[2 + field])
                    continue
                counts[name] += 1
                key = (name, row["name"])
                if counts[name] % 8192 and key not in {
                        ("selector", "alloc"), ("class", "NSApplication"), ("protocol", "NSObject")}:
                    continue
                table = tables[name]
                start = int(table["address"], 16)
                checks = start + 1056 + table["mask"] + 1
                capacity = table["capacity"]
                slot = row["slot"]
                relative, = cache.unpack("<i", checks + capacity + 4 * slot)
                self.assertEqual(row["name_address"], hex(start + relative))
                self.assertEqual(row["name"], cache.string(start + relative))
                self.assertEqual(row["check_byte"], cache.read(checks + slot, 1)[0])
                if name != "selector":
                    objects = checks + capacity * 5
                    raw, = cache.unpack("<Q", objects + slot * 8)
                    if raw & 1:
                        duplicate_index = (raw & ((1 << 48) - 1)) // 2
                        duplicate_start = objects + capacity * 8 + 4 + duplicate_index * 8
                        words = cache.unpack(f"<{raw >> 48}Q", duplicate_start)
                    else:
                        words = [raw]
                    expected = [{"address": hex(base + (word & ((1 << 48) - 1)) // 2),
                                 "image_index": word >> 48} for word in words]
                    self.assertEqual(row["targets"], expected)
                    self.assertTrue(all(target["image_index"] < len(images) for target in expected))
                if key == ("class", "NSApplication"):
                    self.assertEqual(row["targets"][0]["address"], application["address"])
                    self.assertTrue(any(path.endswith("/AppKit")
                                        for path in images[row["targets"][0]["image_index"]]["paths"]))
                if key == ("protocol", "NSObject"):
                    self.assertGreater(len(row["targets"]), 1)
                    for address in {int(target["address"], 16) for target in row["targets"]}:
                        self.assertEqual(cache.string(cache.pointer(address + 8)), "NSObject")
                found.add(key)
            self.assertEqual(child.wait(), 0)
        self.assertEqual(counts, {name: row["occupied"] for name, row in tables.items()})
        self.assertTrue({("selector", "alloc"), ("class", "NSApplication"),
                         ("protocol", "NSObject")} <= found)
