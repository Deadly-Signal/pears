# SPDX-License-Identifier: MIT
"""Independent target and backing-pool accounting for the Tahoe cache."""
import bisect
from collections import Counter
import json
import os
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from categories import class_reference
from images import image_paths
from stub_survey import cache_sections
from test_objc_rust_cache_literals import records

SIZES = {
    "__objc_intobj": 24, "__objc_floatobj": 16, "__objc_doubleobj": 16,
    "__objc_arrayobj": 24, "__objc_dictobj": 40, "__objc_dataobj": 24,
    "__objc_dateobj": 16, "__cfstring": 32,
}


@unittest.skipUnless(BIN.exists() and os.getenv("OBJC_TEST_CACHE"), "requires Rust binary and cache")
class LiteralAuditTests(unittest.TestCase):
    def test_independent_targets_and_pool_coverage(self):
        path = os.environ["OBJC_TEST_CACHE"]
        report = json.loads(subprocess.check_output([BIN, "literal-audit", path]))
        self.assertEqual(report["findings"], [])
        with CacheSet(path) as cache:
            spans = []
            pools = {}
            for image in image_paths(cache):
                for segment, name, start, size in cache_sections(cache, image):
                    segment, name = segment.decode(), name.decode()
                    if size:
                        spans.append((start, start + size, segment, name))
                    if ((segment.startswith("__DATA") and name == "__objc_arraydata") or
                        ((segment.startswith("__DATA") or segment.startswith("__TEXT"))
                         and name == "__objc_databytes")):
                        pools[(hex(image), f"{segment},{name}", hex(start))] = bytearray(size)
            spans.sort()
            starts = [span[0] for span in spans]
            # Reject overlapping input instead of silently choosing one match.
            self.assertTrue(all(a[1] <= b[0] for a, b in zip(spans, spans[1:])))
            by_image = {}
            for key, bitmap in pools.items():
                by_image.setdefault((key[0], key[1].split(",")[1]), []).append((key, bitmap))
            counts = Counter()
            target_cache = {}
            classes = {}
            for row in records(cache):
                fields = []
                if "objects" in row:
                    fields.append(("__objc_arraydata", int(row["objects_address"], 16), row["objects"], row["count"] * 8))
                if "keys" in row:
                    fields.append(("__objc_arraydata", int(row["keys_address"], 16), row["keys"], row["count"] * 8))
                if "bytes_hex" in row:
                    fields.append(("__objc_databytes", int(row["bytes_address"], 16), [], row["length"]))
                for name, address, values, length in fields:
                    if length:
                        candidates = [(key, mask) for key, mask in by_image[(row["image"], name)]
                                      if int(key[2], 16) <= address
                                      and address + length <= int(key[2], 16) + len(mask)]
                        self.assertEqual(len(candidates), 1)
                        key, mask = candidates[0]
                        offset = address - int(key[2], 16)
                        mask[offset:offset + length] = b"\1" * length
                    for value in values:
                        self.assertIsNotNone(value)
                        address = int(value, 16)
                        if address not in target_cache:
                            index = bisect.bisect_right(starts, address) - 1
                            self.assertGreaterEqual(index, 0)
                            start, end, segment, name = spans[index]
                            self.assertLess(address, end)
                            if name in SIZES:
                                self.assertEqual((address - start) % SIZES[name], 0)
                                self.assertLessEqual(address + SIZES[name], end)
                            else:
                                self.assertEqual(name, "__const_cfobj2")
                            isa = cache.pointer(address)
                            if isa not in classes:
                                classes[isa] = class_reference(cache, isa, "objc")["name"]
                            target_cache[address] = f"{segment},{name}:{classes[isa]}"
                        counts[target_cache[address]] += 1
            self.assertEqual(dict(counts), report["target_counts"])
            self.assertEqual(len(target_cache), report["unique_targets"])
            self.assertEqual(len(pools), len(report["pool_sections"]))
            for row in report["pool_sections"]:
                key = (row["image"], row["section"], row["address"])
                mask = pools[key]
                referenced = sum(mask)
                raw = cache.read(int(row["address"], 16), len(mask))
                nonzero = sum(not used and byte != 0 for used, byte in zip(mask, raw))
                self.assertEqual(row["referenced_bytes"], referenced, key)
                self.assertEqual(row["unreferenced_nonzero_bytes"], nonzero, key)
                # Verify every reported gap exactly covers the inverse bitmap.
                remaining = bytearray(len(mask))
                for gap in row["unreferenced_ranges"]:
                    start = int(gap["address"], 16) - int(row["address"], 16)
                    end = start + gap["size"]
                    self.assertFalse(any(mask[start:end]), key)
                    self.assertFalse(any(remaining[start:end]), key)
                    self.assertEqual(sum(b != 0 for b in raw[start:end]), gap["nonzero_bytes"])
                    remaining[start:end] = b"\1" * (end - start)
                self.assertEqual(sum(remaining), len(mask) - referenced, key)
        print(f"Verified {sum(counts.values())} slots, {len(target_cache)} unique targets, "
              f"and {len(pools)} backing pools")


if __name__ == "__main__":
    unittest.main()
