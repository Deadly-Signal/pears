# SPDX-License-Identifier: MIT
"""Compare complete Rust metadata records against the Python reference."""
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_categories import category_fixture
from test_objc_metadata import CacheSet, MachO, inventory, properties, protocol_graph, protocols
from categories import categories
from symbols import class_symbols


BIN = Path(__file__).resolve().parents[1] / "tools/objc-list-rs/target/release/objc-list"


def category_image(flags, include_stub):
    data = bytearray(0x400)
    sections = [("__objc_imageinfo", 0x300, 0), ("__objc_catlist", 0x308, 0x1800),
                ("__objc_nlcatlist", 0x310, 0x1800)]
    if include_stub:
        sections.append(("__objc_catlist2", 0x318, 0x1880))
    command_size = 72 + 80 * len(sections)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 1, command_size)
    struct.pack_into("<II16sQQQQ", data, 32, 0x19, command_size,
                     b"__DATA_CONST", 0x1000, len(data), 0, len(data))
    struct.pack_into("<I", data, 96, len(sections))
    for index, (name, offset, value) in enumerate(sections):
        struct.pack_into("<16s16sQQ", data, 104 + 80 * index, name.encode(),
                         b"__DATA_CONST", 0x1000 + offset, 8)
        struct.pack_into("<Q", data, offset, value)
    struct.pack_into("<II", data, 0x300, 0, flags)
    return data


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class MetadataParityTests(unittest.TestCase):
    def compare(self, expected, command, path, *args):
        self.assertEqual(json.loads(subprocess.check_output(
            [BIN, command, path, *args])), expected)

    def test_split_cache_metadata(self):
        with tempfile.TemporaryDirectory() as directory:
            path = str(category_fixture(directory))
            image = Path(directory) / "image"
            with CacheSet(path) as cache:
                self.compare(properties(cache, 0x1701), "properties", path, "1701")
                self.compare(protocols(cache, 0x1721), "protocol-refs", path, "1721")
                self.compare(protocol_graph(cache, [0x2500, 0x2580, 0x2500]),
                             "protocol-graph", path, "2500", "2580", "2500")
                for flags, include_stub in ((0, False), (0x40, True)):
                    data = category_image(flags, include_stub)
                    image.write_bytes(data)
                    self.compare(categories(MachO(data), cache), "categories", path, image)
                # Defined external class symbols are merged only on request.
                symbols = bytearray(128)
                struct.pack_into("<I", symbols, 0, 0xfeedfacf)
                struct.pack_into("<II", symbols, 16, 1, 24)
                struct.pack_into("<IIIIII", symbols, 32, 2, 24, 56, 1, 72, 56)
                struct.pack_into("<IBBHQ", symbols, 56, 1, 0x0f, 1, 0, 0x2d00)
                name = b"_OBJC_CLASS_$_StubName\0"
                symbols[73:73 + len(name)] = name
                symbol_path = Path(directory) / "symbols"
                symbol_path.write_bytes(symbols)
                self.compare(categories(MachO(data), cache, class_symbols(MachO(symbols))),
                             "categories", path, image, "--symbol-image", symbol_path)

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and AppKit fixtures")
    def test_tahoe_appkit(self):
        path = os.environ["OBJC_TEST_CACHE"]
        image_path = os.environ["OBJC_TEST_IMAGE"]
        image = MachO(Path(image_path).read_bytes())
        app = next(item for item in inventory(image)["classes"] if item["name"] == "NSApplication")
        with CacheSet(path) as cache:
            property_pointer = app["properties_address"]
            protocol_pointer = app["protocols_address"]
            self.compare(properties(cache, int(property_pointer, 16)), "properties", path, property_pointer)
            refs = protocols(cache, int(protocol_pointer, 16))
            self.compare(refs, "protocol-refs", path, protocol_pointer)
            roots = [item["address"] for group in refs for item in group["protocols"]]
            self.compare(protocol_graph(cache, [int(root, 16) for root in roots]),
                         "protocol-graph", path, *roots)
            self.compare(categories(image, cache), "categories", path, image_path)

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_GROUPACTIVITIES_IMAGE"),
                         "set Tahoe cache and GroupActivities fixtures")
    def test_tahoe_swift_categories(self):
        path = os.environ["OBJC_TEST_CACHE"]
        image_path = os.environ["OBJC_TEST_GROUPACTIVITIES_IMAGE"]
        image = MachO(Path(image_path).read_bytes())
        with CacheSet(path) as cache:
            expected = categories(image, cache)
            self.assertTrue(any(item["class"].get("swift_type") for item in expected["categories"]))
            self.compare(expected, "categories", path, image_path)


if __name__ == "__main__":
    unittest.main()
