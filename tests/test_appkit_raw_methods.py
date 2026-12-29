# SPDX-License-Identifier: MIT
"""Optional real-image regression for the selected raw method encodings."""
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


@unittest.skipUnless(CACHE and IMAGE and PEAR, "set cache, Tahoe image and PEAR_APPKIT_IMAGE")
class RawMethodTests(unittest.TestCase):
    def test_selected_encodings_and_category_provenance(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "raw"
            subprocess.run([
                ROOT / "AppKit/scripts/compare-raw-methods.sh", CACHE, IMAGE, PEAR, output,
            ], cwd=ROOT, check=True)
            report = json.loads((output / "comparison.json").read_text())
        rows = report["methods"]
        self.assertEqual(len(rows), 14)
        self.assertTrue(all(row["status"] == "matching_encoding" for row in rows))
        run = next(row for row in rows if row["class"] == "NSApplication" and row["selector"] == "run")
        self.assertIn("OpenRun", run["target_sources"])
        self.assertEqual(run["target_encodings"], ["v16@0:8"])
        display = next(row for row in rows if row["class"] == "NSView" and row["selector"] == "display")
        self.assertIn("OpenDrawing", display["target_sources"])
        self.assertEqual(report["unresolved_external_categories"], 9)


if __name__ == "__main__":
    unittest.main()
