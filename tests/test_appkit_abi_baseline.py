# SPDX-License-Identifier: MIT
"""Real-image ABI baseline regression for the first-window slice.

Runs the checked-in first-window raw selector manifest and class-layout
comparison against the exact repository AppKit build, then verifies the
recorded baseline tolerances. Set OBJC_TEST_CACHE, OBJC_TEST_IMAGE, and
PEAR_APPKIT_IMAGE to run it.
"""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
CACHE = os.getenv("OBJC_TEST_CACHE")
IMAGE = os.getenv("OBJC_TEST_IMAGE")
PEAR = os.getenv("PEAR_APPKIT_IMAGE")

# These four classes preserve Tahoe's byte size and ivar offsets, but the
# reference stores opaque/reserved type strings that Clang cannot emit for
# concrete local fields. They are tracked explicitly, not silently ignored.
OPAQUE_TYPE_CLASSES = {
    "NSBackgroundExtensionView",
    "NSGlassEffectContainerView",
    "NSGlassEffectView",
    "NSScreen",
}


@unittest.skipUnless(CACHE and IMAGE and PEAR,
                     "set cache, Tahoe image and PEAR_APPKIT_IMAGE")
class FirstWindowAbiBaselineTests(unittest.TestCase):
    def test_selected_method_encodings_and_memory_layouts(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "abi"
            subprocess.run([
                ROOT / "AppKit/scripts/compare-raw-methods.sh",
                CACHE, IMAGE, PEAR, output,
            ], cwd=ROOT, check=True)
            report = json.loads((output / "comparison.json").read_text())

        summary = report["summary"]
        self.assertEqual(summary["methods_compared"], 403)
        self.assertEqual(summary["matching_method_encodings"], 403)
        self.assertEqual(summary["different_or_missing_method_encodings"], 0)
        self.assertEqual(summary["class_layouts_compared"], 31)
        self.assertEqual(summary["matching_memory_layouts"], 31)
        self.assertEqual(summary["external_superclasses_unresolved"], 0)
        # Finder's two AppKit-only class imports not present in the 403-method
        # first-window selector slice are covered by the compatibility fixture.
        compatibility = (ROOT / "AppKit/tests/finder_compatibility.m").read_text()
        self.assertIn("[NSAffineTransform transform]", compatibility)
        self.assertIn("[[NSShadow alloc] init]", compatibility)

        mismatched_types = {
            row["class"]
            for row in report["classes"]
            if not row["ivar_type_encodings_match"]
        }
        self.assertLessEqual(mismatched_types, OPAQUE_TYPE_CLASSES)
        for row in report["classes"]:
            self.assertTrue(row["instance_start_matches"], row["class"])
            self.assertTrue(row["instance_size_matches"], row["class"])
            self.assertTrue(row["ivar_layout_matches"], row["class"])
            self.assertEqual(row["superclass_status"], "matching_superclass")


if __name__ == "__main__":
    unittest.main()
