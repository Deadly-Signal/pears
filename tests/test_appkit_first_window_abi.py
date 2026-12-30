# SPDX-License-Identifier: MIT
"""Tahoe 25G229 real-cache integration test for the first-window ABI."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
OBJC = ROOT / "tools/objc-list-rs/target/release/objc-list"
ABI = ROOT / "tools/appkit-abi/target/release/appkit-abi"
CACHE = os.getenv("OBJC_TEST_CACHE")
IMAGE = os.getenv("OBJC_TEST_IMAGE")


@unittest.skipUnless(CACHE and IMAGE and OBJC.exists() and ABI.exists(),
                     "requires release tools, OBJC_TEST_CACHE and OBJC_TEST_IMAGE")
class FirstWindowAbiTests(unittest.TestCase):
    def test_real_window_accessibility_screen_and_panel_types(self):
        # Keep generated Apple metadata outside the tracked repository tree.
        with tempfile.TemporaryDirectory() as directory:
            inventory = Path(directory) / "inventory.jsonl"
            with inventory.open("wb") as output:
                subprocess.run([OBJC, CACHE, "--image", IMAGE], stdout=output, check=True)
            result = json.loads(subprocess.check_output([ABI, inventory]))
        classes = result["classes"]
        manifest = json.loads(
            (ROOT / "AppKit/first-window-raw-selectors.json").read_text(encoding="utf-8")
        )
        self.assertEqual(set(classes), {entry["class"] for entry in manifest})
        self.assertTrue({
            "NSApplication", "NSResponder", "NSWindow", "NSView",
            "NSButton", "NSImage", "NSTextField", "NSControl", "NSMenu", "NSMenuItem",
            "NSScrollView", "NSClipView",
            "NSEvent", "NSGraphicsContext", "NSColor", "NSAccessibilityElement",
            "NSScreen", "NSPanel", "NSViewController",
        }.issubset(classes))
        window = classes["NSWindow"]
        self.assertEqual(window["superclass"], "NSResponder")
        methods = {(item["selector"], item["types"]) for item in window["instance"]["methods"]}
        self.assertIn(("close", "v16@0:8"), methods)
        self.assertIn(("makeKeyAndOrderFront:", "v24@0:8@16"), methods)
        self.assertIn(
            ("initWithContentRect:styleMask:backing:defer:",
             "@68@0:8{CGRect={CGPoint=dd}{CGSize=dd}}16Q48Q56c64"),
            methods,
        )
        self.assertTrue(any(item["origin"] for item in window["instance"]["methods"]))
        self.assertTrue(any(ivar["name"] == "_firstResponder" for ivar in window["ivars"]))

        accessibility = classes["NSAccessibilityElement"]
        self.assertEqual(accessibility["superclass"], "NSObject")
        self.assertEqual(accessibility["instance_size"], 8)
        self.assertEqual(accessibility["ivars"], [])
        factory_types = {
            method["types"] for method in accessibility["class"]["methods"]
            if method["selector"] == "accessibilityElementWithRole:frame:label:parent:"
        }
        self.assertEqual(factory_types, {
            "@72@0:8@16{CGRect={CGPoint=dd}{CGSize=dd}}24@56@64",
        })

        screen = classes["NSScreen"]
        self.assertEqual(screen["superclass"], "NSObject")
        self.assertEqual(screen["instance_size"], 312)
        self.assertEqual(len(screen["ivars"]), 1)
        self.assertEqual(screen["ivars"][0]["name"], "_state")
        self.assertEqual(screen["ivars"][0]["offset"], 8)
        self.assertEqual(screen["ivars"][0]["size"], 304)

        panel = classes["NSPanel"]
        self.assertEqual(panel["superclass"], "NSWindow")
        self.assertEqual(panel["instance_size"], 513)
        self.assertEqual(panel["ivars"], [])

        controller = classes["NSViewController"]
        self.assertEqual(controller["superclass"], "NSResponder")
        self.assertEqual(controller["instance_size"], 116)
        controller_ivars = {
            item["name"]: (item["offset"], item["size"])
            for item in controller["ivars"]
        }
        self.assertEqual(controller_ivars["_nibName"], (32, 8))
        self.assertEqual(controller_ivars["view"], (64, 8))
        self.assertEqual(controller_ivars["_reserved"], (112, 4))


if __name__ == "__main__":
    unittest.main()
