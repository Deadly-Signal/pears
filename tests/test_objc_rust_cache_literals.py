# SPDX-License-Identifier: MIT
"""Compare every cache literal field with an independent Python cache reader."""
from collections import Counter
import itertools
import json
import math
import os
import struct
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import image_paths
from stub_survey import cache_sections

STRIDES = {
    b"__objc_intobj": 24, b"__objc_floatobj": 16, b"__objc_doubleobj": 16,
    b"__objc_dateobj": 16, b"__objc_dataobj": 24,
    b"__objc_arrayobj": 24, b"__objc_dictobj": 40,
}


def float_value(value):
    if math.isnan(value):
        return "nan"
    if math.isinf(value):
        return "-inf" if value < 0 else "inf"
    return value


def records(cache):
    """Read cache records independently, including each rebased vector slot."""
    for image in image_paths(cache):
        for segment, name, base, size in cache_sections(cache, image):
            if not segment.startswith(b"__DATA") or name not in STRIDES:
                continue
            stride = STRIDES[name]
            if size % stride:
                raise ValueError(f"invalid {name!r} size at {image:#x}")
            for address in range(base, base + size, stride):
                raw = cache.read(address, stride)
                word = lambda offset: struct.unpack_from("<Q", raw, offset)[0]
                row = {
                    "image": hex(image), "section": f"{segment.decode()},{name.decode()}",
                    "address": hex(address), "isa_address": hex(cache.pointer(address)),
                }
                if name == b"__objc_intobj":
                    encoding = cache.pointer(address + 8)
                    row.update(encoding_address=hex(encoding), encoding=cache.string(encoding),
                               signed_storage=struct.unpack_from("<q", raw, 16)[0])
                elif name in (b"__objc_floatobj", b"__objc_doubleobj", b"__objc_dateobj"):
                    code = "f" if name == b"__objc_floatobj" else "d"
                    bits = struct.unpack_from("<I" if code == "f" else "<Q", raw, 8)[0]
                    row.update(value_bits=f"{bits:0{8 if code == 'f' else 16}x}",
                               value=float_value(struct.unpack_from("<" + code, raw, 8)[0]))
                elif name in (b"__objc_arrayobj", b"__objc_dictobj"):
                    is_dict = name == b"__objc_dictobj"
                    count = word(16 if is_dict else 8)
                    objects = cache.pointer(address + (32 if is_dict else 16))

                    def vector(pointer):
                        return [hex(value) if value else None
                                for value in (cache.pointer(pointer + index * 8)
                                              for index in range(count))]

                    row.update(count=count, objects_address=hex(objects), objects=vector(objects))
                    if is_dict:
                        keys = cache.pointer(address + 24)
                        row.update(options=word(8), keys_address=hex(keys), keys=vector(keys))
                else:
                    length = word(8)
                    pointer = cache.pointer(address + 16)
                    row.update(length=length, bytes_address=hex(pointer),
                               bytes_hex=cache.read(pointer, length).hex())
                yield row


@unittest.skipUnless(BIN.exists() and os.getenv("OBJC_TEST_CACHE"), "requires Rust binary and cache")
class CacheLiteralParityTests(unittest.TestCase):
    def test_every_tahoe_literal_field(self):
        path = os.environ["OBJC_TEST_CACHE"]
        counts = Counter()
        with CacheSet(path) as cache, subprocess.Popen(
            [BIN, "cache-literals", path], stdout=subprocess.PIPE, text=True,
        ) as process:
            try:
                for expected, actual in itertools.zip_longest(records(cache), process.stdout):
                    self.assertIsNotNone(expected, "unexpected extra Rust record")
                    self.assertIsNotNone(actual, f"missing Rust record at {expected['address']}")
                    self.assertEqual(json.loads(actual), expected, expected["address"])
                    counts[expected["section"].split(",")[1]] += 1
                self.assertEqual(process.wait(), 0)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
                process.stdout.close()
        self.assertTrue(all(counts[name.decode()] > 0 for name in STRIDES))
        print(f"Compared {sum(counts.values())} complete literal records: {dict(counts)}")

    @unittest.skipUnless(os.getenv("OBJC_TEST_IMAGE"), "requires extracted image")
    def test_cache_stream_matches_extracted_decoders(self):
        path, image = os.environ["OBJC_TEST_CACHE"], os.environ["OBJC_TEST_IMAGE"]
        extracted = {}
        for command in ("numbers", "collections", "data-literals"):
            for row in json.loads(subprocess.check_output([BIN, command, path, image])):
                self.assertNotIn("error", row)
                self.assertNotIn("cache_bytes_hex", row)
                self.assertNotIn(row["address"], extracted)
                extracted[row["address"]] = row
        self.assertTrue(extracted)
        matched = 0
        with subprocess.Popen([BIN, "cache-literals", path], stdout=subprocess.PIPE, text=True) as process:
            try:
                for line in process.stdout:
                    actual = json.loads(line)
                    other = extracted.get(actual["address"])
                    if other is None:
                        continue
                    for key, value in actual.items():
                        if key in ("image", "value_bits"):
                            continue
                        extracted_key = "time_interval" if (
                            key == "value" and actual["section"].endswith("__objc_dateobj")
                        ) else key
                        self.assertEqual(value, other[extracted_key],
                                         (actual["address"], extracted_key))
                    matched += 1
                self.assertEqual(process.wait(), 0)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
                process.stdout.close()
        self.assertEqual(matched, len(extracted))
        print(f"Compared {matched} cache literals with extracted-image decoders")


if __name__ == "__main__":
    unittest.main()
