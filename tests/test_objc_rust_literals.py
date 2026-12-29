# SPDX-License-Identifier: MIT
"""Complete Rust/Python parity for literal records and reference slots."""
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_methods import CacheSet, MachO, split_cache
from collection_literals import collections_in_image
from data_literals import data_literals
from number_literals import numbers
from objc_references import references


BIN = Path(__file__).resolve().parents[1] / "tools/objc-list-rs/target/release/objc-list"
DECODERS = {
    "numbers": numbers,
    "collections": collections_in_image,
    "data-literals": data_literals,
    "references": references,
}


def synthetic_literals(directory):
    cache_path = split_cache(directory)
    sub_path = cache_path.with_name("cache.01")
    sub = bytearray(sub_path.read_bytes())
    classes = {}
    for index, name in enumerate(("IntegerNumber", "FloatNumber", "DoubleNumber",
                                  "Array", "Dictionary", "Data", "Date")):
        offset = 0x600 + index * 0x100
        address = 0x2000 + offset
        classes[name] = address
        struct.pack_into("<Q", sub, offset + 32, (address + 0x40) | 2)
        struct.pack_into("<Q", sub, offset + 0x58, address + 0x80)
        raw = f"NSConstant{name}\0".encode()
        sub[offset + 0x80:offset + 0x80 + len(raw)] = raw
    sub[0xe00:0xe02] = b"Q\0"
    sub[0xf00:0xf03] = b"a\0c"
    sub_path.write_bytes(sub)

    sections = (
        ("__DATA", "__objc_intobj", 0x800, struct.pack("<QQq", classes["IntegerNumber"], 0x2e00, -1)),
        ("__DATA", "__objc_floatobj", 0x820, struct.pack("<QI4xQI4x", classes["FloatNumber"],
                                                        0x7fc00001, 0, 0)),
        ("__DATA", "__objc_doubleobj", 0x850, struct.pack("<Qd", classes["DoubleNumber"], float("-inf"))),
        ("__DATA", "__objc_arrayobj", 0x870, struct.pack("<6Q", classes["Array"], 2, 0x2900,
                                                       classes["Array"], 3, 0x2900)),
        ("__DATA", "__objc_dictobj", 0x8b0, struct.pack("<5Q", classes["Dictionary"], 7, 1, 0x2908, 0x2900)),
        ("__DATA", "__objc_arraydata", 0x900, struct.pack("<QQ", 0, classes["Date"])),
        ("__DATA", "__objc_dataobj", 0x920, struct.pack("<6Q", classes["Data"], 3, 0x2f00,
                                                      classes["Data"], 3, 0x2f01)),
        ("__DATA", "__objc_dateobj", 0x960, struct.pack("<Qd", classes["Date"], -0.0)),
        ("__TEXT", "__objc_databytes", 0xf00, b"a\0b"),
        ("__DATA", "__objc_selrefs", 0x980, struct.pack("<3Q", 0x1300, 0, 0xdead)),
        ("__DATA", "__objc_classrefs", 0x998, struct.pack("<3Q", classes["Date"], classes["Date"], 0x2d00)),
        ("__DATA", "__objc_superrefs", 0x9b0, struct.pack("<Q", classes["Data"])),
    )
    data = bytearray(0x1000)
    command_size = 72 + 80 * len(sections)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 1, command_size)
    struct.pack_into("<II16sQQQQ", data, 32, 0x19, command_size,
                     b"__DATA", 0x2000, len(data), 0, len(data))
    struct.pack_into("<I", data, 96, len(sections))
    for index, (segment, name, offset, raw) in enumerate(sections):
        struct.pack_into("<16s16sQQ", data, 104 + 80 * index, name.encode(), segment.encode(),
                         0x2000 + offset, len(raw))
        data[offset:offset + len(raw)] = raw
    image_path = Path(directory) / "literals"
    image_path.write_bytes(data)
    return str(cache_path), image_path


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class LiteralParityTests(unittest.TestCase):
    def compare(self, cache_path, image_path, commands):
        image = MachO(Path(image_path).read_bytes())
        with CacheSet(cache_path) as cache:
            for command in commands:
                with self.subTest(command=command, image=image_path):
                    expected = list(DECODERS[command](image, cache))
                    actual = json.loads(subprocess.check_output([BIN, command, cache_path, image_path]))
                    self.assertEqual(len(actual), len(expected))
                    for index, (rust, python) in enumerate(zip(actual, expected)):
                        self.assertEqual(rust, python, f"{command} record {index}")

    def test_synthetic(self):
        with tempfile.TemporaryDirectory() as directory:
            cache_path, image_path = synthetic_literals(directory)
            self.compare(cache_path, image_path, DECODERS)

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and AppKit fixtures")
    def test_appkit(self):
        self.compare(os.environ["OBJC_TEST_CACHE"], os.environ["OBJC_TEST_IMAGE"],
                     ("numbers", "collections", "references"))

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_LITERAL_DIR"),
                         "set Tahoe cache and extracted literal fixture directory")
    def test_tahoe_payloads(self):
        root = Path(os.environ["OBJC_TEST_LITERAL_DIR"])
        for image in ("CoreText", "CoreVideo", "ProactiveSupport", "libXTFontStaticRegistryData.dylib"):
            self.compare(os.environ["OBJC_TEST_CACHE"], root / image, ("data-literals",))


if __name__ == "__main__":
    unittest.main()
