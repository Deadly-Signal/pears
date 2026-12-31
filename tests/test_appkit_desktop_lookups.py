# SPDX-License-Identifier: MIT
"""Tests for the static Finder/Dock dynamic lookup call-site parser."""

import importlib.util
import pathlib
import struct
import unittest


SCRIPT = pathlib.Path(__file__).parents[1] / "AppKit/scripts/desktop-lookup-sites.py"
SPEC = importlib.util.spec_from_file_location("desktop_lookup_sites", SCRIPT)
LOOKUPS = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(LOOKUPS)
RESOLUTION_SCRIPT = pathlib.Path(__file__).parents[1] / "AppKit/scripts/audit-desktop-resolution.py"
RESOLUTION_SPEC = importlib.util.spec_from_file_location(
    "audit_desktop_resolution", RESOLUTION_SCRIPT)
RESOLUTION = importlib.util.module_from_spec(RESOLUTION_SPEC)
RESOLUTION_SPEC.loader.exec_module(RESOLUTION)


class CallSiteParserTests(unittest.TestCase):
    def test_repository_surface_classification(self):
        self.assertEqual(
            RESOLUTION.classify("NSView", {"NSView"}, set(), set()), "direct")
        self.assertEqual(
            RESOLUTION.classify("NSWindow", set(), {"NSWindow"}, set()), "reexport")
        self.assertEqual(
            RESOLUTION.classify("openPanel:", set(), set(), {"openPanel:"}), "direct")
        self.assertEqual(
            RESOLUTION.classify("NSPrivateThing", set(), set(), set()), "absent")

    def test_extracts_lookup_calls_deterministically(self):
        text = """
method.foo 0x100001020 [CALL] call sym.imp.NSClassFromString
method.bar 0x100001010 [CALL] call sym.imp.sel_registerName
method.foo 0x100001020 [CALL] call sym.imp.NSClassFromString
"""
        self.assertEqual(
            LOOKUPS.call_sites(text),
            [("0x100001010", "sel_registerName"),
             ("0x100001020", "NSClassFromString")],
        )

    def test_ignores_non_call_mentions(self):
        self.assertEqual(
            LOOKUPS.call_sites("sym.imp.NSClassFromString is mentioned"),
            [],
        )

    def test_macho_address_mapping_and_cfstring_decode(self):
        # Minimal valid x86_64 Mach-O with one file-backed segment. This checks
        # both the vmaddr-to-fileoff translation and the CFString bounds path.
        image = bytearray(0x200)
        struct.pack_into("<IiiIIIII", image, 0, 0xFEEDFACF, 0x01000007,
                         3, 2, 1, 72, 0, 0)
        struct.pack_into("<II", image, 32, 0x19, 72)
        struct.pack_into("<QQQQ", image, 56, 0x1000, 0x200, 0, 0x200)
        struct.pack_into("<QQQQ", image, 0x100, 0x2000, 0x7c8, 0x1080, 7)
        image[0x80:0x87] = b"NSView!"
        segments = LOOKUPS.macho_segments(bytes(image))
        self.assertEqual(LOOKUPS.decode_cfstring(bytes(image), segments, 0x1100),
                         "NSView!")
        self.assertIsNone(LOOKUPS.decode_cfstring(bytes(image), segments, 0x11f0))

    def test_classification_order(self):
        inventories = ({"NSView"}, {"NSWindow", "NSView"})
        self.assertEqual(LOOKUPS.classify("NSView", inventories), "exported")
        self.assertEqual(LOOKUPS.classify("NSWindow", inventories), "declared")
        self.assertEqual(LOOKUPS.classify("NSUnknown", inventories), "unknown")


if __name__ == "__main__":
    unittest.main()
