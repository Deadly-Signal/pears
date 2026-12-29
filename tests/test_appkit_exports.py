# SPDX-License-Identifier: MIT
"""Integration coverage for export-dump comparison."""
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / "tools/appkit-abi/target/release/export-diff"


@unittest.skipUnless(BIN.exists(), "build export-diff --release first")
class ExportDiffTests(unittest.TestCase):
    def test_reexports_aliases_and_missing_names(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "reference").write_text(
                "Exports trie:\n0x123 _present\n[re-export] _alias (_original from Other)\n"
            )
            (root / "dependency").write_text("Exports trie:\n0x100 _dependency\n")
            (root / "target").write_text("Exports trie:\n0x456 _present\n")
            (root / "ref.manifest").write_text(
                f"AppKit\t{root / 'reference'}\nOther\t{root / 'dependency'}\n"
            )
            (root / "target.manifest").write_text(f"AppKit\t{root / 'target'}\n")
            report = json.loads(subprocess.check_output(
                [BIN, root / "ref.manifest", root / "target.manifest"]
            ))
            self.assertEqual(report["common_names"], 1)
            self.assertEqual(report["missing_names"], ["_alias", "_dependency"])
            self.assertEqual(report["reference_explicit"]["_alias"], ["AppKit -> Other:_original"])
            (root / "dependency").write_text("Exports trie:\n[unknown] _bad\n")
            self.assertNotEqual(subprocess.run(
                [BIN, root / "ref.manifest", root / "target.manifest"],
                capture_output=True,
            ).returncode, 0)


if __name__ == "__main__":
    unittest.main()
