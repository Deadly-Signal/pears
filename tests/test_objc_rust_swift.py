# SPDX-License-Identifier: MIT
"""Compare complete Swift metadata JSON from Rust and Python."""
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_methods import CacheSet, MachO, split_cache
from categories import class_reference
from images import header_images
from stub_list import stub_sections
from stub_survey import survey
from swift_context import anonymous_context, context_chain, extension_context, nominal_context
from swift_generic import generic_signature, symbolic_name
from swift_stub import descriptor_details
from symbols import class_symbols


BIN = Path(__file__).resolve().parents[1] / "tools/objc-list-rs/target/release/objc-list"
DECODERS = {
    "swift-context": context_chain,
    "swift-nominal": nominal_context,
    "swift-extension": extension_context,
    "swift-anonymous": anonymous_context,
    "swift-generic": lambda cache, address: {
        "context": nominal_context(cache, address),
        "generic_signature": generic_signature(cache, address),
    },
    "swift-symbolic": symbolic_name,
    "swift-stub": descriptor_details,
}


def synthetic_swift(directory):
    path = split_cache(directory)
    sub_path = path.with_name("cache.01")
    sub = bytearray(sub_path.read_bytes())
    # Swift module, generic nominal descriptor, and a named anonymous parent.
    struct.pack_into("<Iii", sub, 0x600, 0, 0, 0x900 - 0x608)
    struct.pack_into("<Iii", sub, 0x620, 0x91, 0x600 - 0x624, 0x910 - 0x628)
    struct.pack_into("<Ii", sub, 0x700, 0x10002, 0x600 - 0x704)
    struct.pack_into("<i", sub, 0x708, 0x920 - 0x708)
    struct.pack_into("<Iii", sub, 0x730, 1, 0x600 - 0x734, 0x930 - 0x738)
    sub[0x900:0x904] = b"Mod\0"
    sub[0x910:0x915] = b"Pack\0"
    sub[0x920:0x926] = b"local\0"
    sub[0x930:0x936] = b"\x01" + struct.pack("<i", 0x620 - 0x931) + b"\0"
    # Generic signature with a pack, conditional inverted protocol, and value.
    header = 0x620 + 28
    struct.pack_into("<iiHHHH", sub, header, 0, 0, 2, 1, 2, 7)
    sub[header + 16:header + 18] = bytes([0x81, 0x02])
    requirement = header + 20
    struct.pack_into("<IiI", sub, requirement, 31, 0x930 - (requirement + 4), 42)
    tail = requirement + 12
    struct.pack_into("<HHHHHH", sub, tail, 1, 1, 0, 0, 0, 0)
    struct.pack_into("<HHIiI", sub, tail + 12, 1, 1, 31, 0, 99)
    struct.pack_into("<II", sub, tail + 28, 1, 0)
    # Recognizable x86-64 initializer targeting a non-nominal context chain.
    sub[0x800:0x808] = bytes.fromhex("554889e531ff5de9")
    struct.pack_into("<i", sub, 0x808, 0x820 - 0x80c)
    sub[0x820:0x823] = bytes.fromhex("488d35")
    sub[0x827:0x82a] = bytes.fromhex("488d15")
    struct.pack_into("<i", sub, 0x82a, 0x850 - 0x82e)
    sub[0x82e] = 0xe9
    struct.pack_into("<Iiii", sub, 0x850, 16, 0x700 - 0x854, 0x950 - 0x858, 0x820 - 0x85c)
    sub[0x950:0x956] = b"Local\0"
    struct.pack_into("<QQ", sub, 0x980, 1, 0x2800)
    image = bytearray(0x300)
    struct.pack_into("<I", image, 0, 0xfeedfacf)
    struct.pack_into("<II", image, 16, 1, 152)
    struct.pack_into("<II16sQQQQ", image, 32, 0x19, 152,
                     b"__DATA", 0x1000, len(image), 0, len(image))
    struct.pack_into("<I", image, 96, 1)
    struct.pack_into("<16s16sQQ", image, 104, b"__objc_stublist", b"__DATA", 0x1200, 16)
    struct.pack_into("<QQ", image, 0x200, 0x2980, 0x2980)
    sub[0xa00:0xa00 + 184] = image[:184]
    struct.pack_into("<Q", sub, 0xa00 + 136, 0x2b00)
    struct.pack_into("<QQ", sub, 0xb00, 0x2980, 0x2980)
    struct.pack_into("<IIqq", sub, 0xb40, 1, 16, 0x2a00 - 0x2b48, 0x2b80 - 0x2b50)
    sub_path.write_bytes(sub)
    main = bytearray(path.read_bytes())
    struct.pack_into("<QQ", main, 0x88, 0x800, 2)
    struct.pack_into("<QII", main, 0x810, 0x2a00, 184, 0x880)
    struct.pack_into("<QII", main, 0x830, 0x2a00, 184, 0x890)
    main[0x880:0x88a] = b"/original\0"
    main[0x890:0x897] = b"/alias\0"
    struct.pack_into("<Q", main, 0x488, 0x2b40 - 0x1000)
    path.write_bytes(main)
    image_path = Path(directory) / "swift"
    image_path.write_bytes(image)
    return str(path), image_path


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class SwiftParityTests(unittest.TestCase):
    def compare(self, cache_path, command, address, *args):
        with CacheSet(cache_path) as cache:
            python = DECODERS[command](cache, address, *args)
        rust = subprocess.check_output([BIN, command, cache_path, hex(address), *map(str, args)])
        self.assertEqual(json.loads(rust), python)

    def compare_stubs(self, cache_path, image_path):
        image = MachO(Path(image_path).read_bytes())
        symbols = class_symbols(image)
        expected = {}
        with CacheSet(cache_path) as cache:
            for address, slots in stub_sections(image).items():
                row = class_reference(cache, address, "swift_stub", symbols)
                initializer = int(row.get("initializer_address") or "0", 16)
                expected[hex(address)] = {**row, "slots": slots,
                                          "descriptor_details": descriptor_details(cache, initializer)}
        self.assertTrue(expected)
        self.assertEqual(json.loads(subprocess.check_output(
            [BIN, "swift-stubs", cache_path, image_path])), expected)

    def compare_cache_table(self, path, command, reference):
        with CacheSet(path) as cache:
            expected = reference(cache)
        result = subprocess.run([BIN, command, path], capture_output=True)
        self.assertEqual(result.returncode, int(command == "swift-stub-survey" and bool(expected["errors"])),
                         result.stderr)
        actual = json.loads(result.stdout)
        self.assertEqual(actual, expected)
        return actual

    def test_synthetic(self):
        with tempfile.TemporaryDirectory() as directory:
            path, image = synthetic_swift(directory)
            for command, address in (("swift-nominal", 0x2620), ("swift-generic", 0x2620),
                                     ("swift-anonymous", 0x2700), ("swift-extension", 0x2730),
                                     ("swift-context", 0x2850), ("swift-stub", 0x2800)):
                with self.subTest(command=command):
                    self.compare(path, command, address)
            for limit in (2, 6, 8):
                self.compare(path, "swift-symbolic", 0x2930, limit)
            self.compare_stubs(path, image)
            self.compare_cache_table(path, "header-images", header_images)
            self.compare_cache_table(path, "swift-stub-survey", survey)
            sub_path = Path(path).with_name("cache.01")
            sub = bytearray(sub_path.read_bytes())
            struct.pack_into("<i", sub, 0x854, 0x730 - 0x854)
            sub_path.write_bytes(sub)
            result = self.compare_cache_table(path, "swift-stub-survey", survey)
            evidence = result["findings"][0]["symbolic_extensions"][0]
            self.assertEqual(evidence["reference"]["marker"], 1)
            self.assertEqual(evidence["referenced_swift_descriptor"]["qualified_name"], "Mod.Pack")
            # A text suffix makes this a compound mangling, not a single reference.
            sub[0x935:0x937] = b"C\0"
            sub_path.write_bytes(sub)
            result = self.compare_cache_table(path, "swift-stub-survey", survey)
            self.assertNotIn("symbolic_extensions", result["findings"][0])
            self.assertNotIn("textual_contexts", result["findings"][0])

    def test_textual_survey_contexts(self):
        with tempfile.TemporaryDirectory() as directory:
            path, _ = synthetic_swift(directory)
            sub_path = Path(path).with_name("cache.01")
            sub = bytearray(sub_path.read_bytes())
            struct.pack_into("<i", sub, 0x704, 0x730 - 0x704)
            struct.pack_into("<i", sub, 0x708, 0x9a0 - 0x708)
            imported = b"So19AMPTrackTableLockupC"
            private = b"$s6MailUI32HighlightedMessageViewController33_3C455271E3A1741BE17F4489BD4B4A1FLLC"
            for extension, anonymous, expected in (
                (imported, private, ["objc_imported_class", "swift_private_class"]),
                (imported + b"Ma", private + b"Ma", []),
                (b"So019AMPTrackTableLockupC", private.replace(b"LLC", b"LLV"), []),
                (b"So19AMPTrackTableLockupV", private.replace(b"3C45", b"3c45"), []),
                (b"So20AMPTrackTableLockupC", b"$s6MailUI32HighlightedMessageViewControllerC", []),
            ):
                with self.subTest(extension=extension, anonymous=anonymous):
                    sub[0x930:0x950] = extension.ljust(0x20, b"\0")
                    sub[0x9a0:0xa00] = anonymous.ljust(0x60, b"\0")
                    sub_path.write_bytes(sub)
                    result = self.compare_cache_table(path, "swift-stub-survey", survey)
                    finding = result["findings"][0]
                    self.assertEqual(finding["status"], "non_nominal")
                    self.assertEqual([evidence["kind"] for evidence in finding.get("textual_contexts", [])],
                                     expected)

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE"), "set Tahoe cache")
    def test_tahoe(self):
        path = os.environ["OBJC_TEST_CACHE"]
        for address in (0x7ffb13969be8, 0x7ffb13969c44, 0x7ffb13969db8,
                        0x7ffb1396ae2c, 0x7ff8050f6d70):
            self.compare(path, "swift-generic", address)
        for command, address in (("swift-nominal", 0x7ffb13969c44),
                                 ("swift-extension", 0x7ffb1396a8cc),
                                 ("swift-extension", 0x7ffb1396ca1c),
                                 ("swift-anonymous", 0x7ffb13969e6c)):
            self.compare(path, command, address)
        for address in (0x7ffb1395ff9a, 0x7ffb1395ffa0):
            self.compare(path, "swift-symbolic", address, 24)
        self.compare_cache_table(path, "header-images", header_images)
        report = self.compare_cache_table(path, "swift-stub-survey", survey)
        findings = {row["slot"]: row for row in report["findings"]}
        for slot, raw in (("0x7ff9441a8c20", "024de53a28"), ("0x7ffa43e4f3f0", "0293e19c25")):
            row = findings[slot]
            self.assertEqual(row["status"], "non_nominal")
            self.assertEqual(row["descriptor_details"]["context_chain"]["contexts"][1]
                             ["extended_context"]["raw_hex"], raw)
            evidence, = row["symbolic_extensions"]
            self.assertEqual(evidence["reference"]["marker"], 2)
            self.assertEqual(evidence["reference"]["validation"]["descriptor_address"], "0x7ffb1929ccac")
            self.assertEqual(evidence["referenced_swift_descriptor"]["qualified_name"],
                             "SwiftUI._IntelligenceSupport")
        amp = findings["0x7ffb44651308"]
        self.assertEqual(amp["status"], "non_nominal")
        self.assertEqual(amp["textual_contexts"], [{
            "context_descriptor": "0x7ffb1addb198", "kind": "objc_imported_class",
            "mangled_name": "So19AMPTrackTableLockupC", "class_name": "AMPTrackTableLockup",
        }])
        mail = findings["0x7ffa4340e4a8"]
        self.assertEqual(mail["status"], "non_nominal")
        evidence, = mail["textual_contexts"]
        self.assertEqual(evidence["kind"], "swift_private_class")
        self.assertEqual(evidence["module"], "MailUI")
        self.assertEqual(evidence["class_name"], "HighlightedMessageViewController")
        self.assertEqual(evidence["private_discriminator"], "_3C455271E3A1741BE17F4489BD4B4A1F")

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_GROUPACTIVITIES_IMAGE"),
                         "set Tahoe cache and GroupActivities image")
    def test_tahoe_stubs(self):
        self.compare_stubs(os.environ["OBJC_TEST_CACHE"], os.environ["OBJC_TEST_GROUPACTIVITIES_IMAGE"])


if __name__ == "__main__":
    unittest.main()
