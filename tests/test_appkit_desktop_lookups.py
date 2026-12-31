# SPDX-License-Identifier: MIT
"""Tests for the static Finder/Dock dynamic lookup call-site parser."""

import importlib.util
import pathlib
import unittest


SCRIPT = pathlib.Path(__file__).parents[1] / "AppKit/scripts/desktop-lookup-sites.py"
SPEC = importlib.util.spec_from_file_location("desktop_lookup_sites", SCRIPT)
LOOKUPS = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(LOOKUPS)


class CallSiteParserTests(unittest.TestCase):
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


if __name__ == "__main__":
    unittest.main()
