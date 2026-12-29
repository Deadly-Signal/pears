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
    def test_real_nswindow_types_and_seven_classes(self):
        # Keep generated Apple metadata outside the tracked repository tree.
        with tempfile.TemporaryDirectory() as directory:
            inventory = Path(directory) / "inventory.jsonl"
            with inventory.open("wb") as output:
                subprocess.run([OBJC, CACHE, "--image", IMAGE], stdout=output, check=True)
            result = json.loads(subprocess.check_output([ABI, inventory]))
        classes = result["classes"]
        self.assertEqual(set(classes), {
            "NSApplication", "NSResponder", "NSWindow", "NSView",
            "NSEvent", "NSGraphicsContext", "NSColor",
        })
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


if __name__ == "__main__":
    unittest.main()
