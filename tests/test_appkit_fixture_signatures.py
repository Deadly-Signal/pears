# SPDX-License-Identifier: MIT
"""Optional Tahoe/pearOS integration test for selected smoke declarations."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
CACHE = os.getenv("OBJC_TEST_CACHE")
PEAR = os.getenv("PEAR_APPKIT_IMAGE")


@unittest.skipUnless(CACHE and PEAR, "set OBJC_TEST_CACHE and PEAR_APPKIT_IMAGE")
class FixtureSignaturesTests(unittest.TestCase):
    def test_nine_selected_declarations_include_openrun_category(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "report"
            subprocess.run([
                ROOT / "AppKit/scripts/compare-fixture-signatures.sh",
                CACHE, "/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit",
                PEAR, output,
            ], cwd=ROOT, check=True)
            rows = json.loads((output / "results.json").read_text())
        self.assertEqual(len(rows), 9)
        self.assertTrue(all(row["status"] == "matching_declaration" for row in rows))
        run = next(row for row in rows if row["class"] == "NSApplication" and row["selector"] == "run")
        self.assertEqual(run["target_types"], [["void"]])


if __name__ == "__main__":
    unittest.main()
