# SPDX-License-Identifier: MIT
"""Host integration tests for the AppKit progress CLI and live terminal."""
import json
import fcntl
import os
from pathlib import Path
import pty
import select
import shutil
import subprocess
import struct
import tempfile
import termios
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / "tools/appkit-progress/target/release/appkit-progress"


@unittest.skipUnless(BIN.exists(), "build appkit-progress --release first")
class AppKitProgressTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        shutil.copytree(ROOT / "AppKit", self.root / "AppKit", ignore=shutil.ignore_patterns("build"))
        shutil.copytree(ROOT / "tools/appkit-progress/src", self.root / "tools/appkit-progress/src")
        (self.root / "tests").mkdir()
        shutil.copy(ROOT / "tests/test_appkit_first_window_abi.py", self.root / "tests")
        shutil.copy(ROOT / "tests/test_appkit_abi_baseline.py", self.root / "tests")
        shutil.copy(ROOT / "README.md", self.root / "README.md")

    def run_cli(self, *args):
        return subprocess.run([BIN, *args], cwd=self.root, capture_output=True, text=True)

    def test_readme_drift_and_recovery(self):
        self.assertEqual(self.run_cli("--check").returncode, 0)
        with (self.root / "README.md").open("a") as doc:
            doc.write("\nKeep this text.\n")
        manifest = self.root / "AppKit/progress.json"
        data = json.loads(manifest.read_text())
        # Drop the last compatibility gate's evidence so the rendered progress
        # table changes (all gates are otherwise verified).
        data[3]["gates"][2].pop("evidence", None)
        manifest.write_text(json.dumps(data))
        self.assertNotEqual(self.run_cli("--check").returncode, 0)
        self.assertEqual(self.run_cli("--write").returncode, 0)
        self.assertEqual(self.run_cli("--check").returncode, 0)
        self.assertIn("Keep this text.", (self.root / "README.md").read_text())

    def test_bad_manifest_and_noninteractive_watch_fail(self):
        manifest = self.root / "AppKit/progress.json"
        data = json.loads(manifest.read_text())
        data[0]["gates"][0]["evidence"] = "missing"
        manifest.write_text(json.dumps(data))
        result = self.run_cli("--check")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("missing repository evidence", result.stderr)
        result = self.run_cli("--watch")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("interactive terminal", result.stderr)

    def test_live_terminal_reload_and_quit(self):
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 28, 100, 0, 0))
        self.addCleanup(os.close, master)
        process = subprocess.Popen(
            [BIN, "--watch"], cwd=self.root, stdin=slave, stdout=slave, stderr=slave,
            env={**os.environ, "TERM": "xterm-256color"}, close_fds=True,
        )
        os.close(slave)
        self.addCleanup(lambda: process.poll() is None and process.kill())

        def receive_until(needle):
            output = b""
            deadline = time.monotonic() + 5
            while needle not in output and time.monotonic() < deadline:
                if select.select([master], [], [], 0.2)[0]:
                    output += os.read(master, 65536)
            self.assertIn(needle, output)

        receive_until(b"APPKIT / LIVE PROGRESS")
        manifest = self.root / "AppKit/progress.json"
        data = json.loads(manifest.read_text())
        data[0]["name"] = "LIVE UPDATE TEST"
        manifest.write_text(json.dumps(data))
        receive_until(b"LIVE UPDATE TEST")
        os.write(master, b"q")
        self.assertEqual(process.wait(timeout=5), 0)


if __name__ == "__main__":
    unittest.main()
