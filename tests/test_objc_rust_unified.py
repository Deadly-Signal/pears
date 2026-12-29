# SPDX-License-Identifier: MIT
"""Ordered JSONL and diagnostic parity for Rust's unified Objective-C CLI."""

import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "tools/objc-list"), str(ROOT / "tests")]
from test_objc_categories import category_fixture  # noqa: E402
from test_objc_inventory import image_fixture  # noqa: E402
from test_objc_rust_swift import synthetic_swift  # noqa: E402
from test_objc_stub import symbol_image  # noqa: E402

BIN = ROOT / "tools/objc-list-rs/target/release/objc-list"
PYTHON = ROOT / "tools/objc-list/unified.py"


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class UnifiedParityTests(unittest.TestCase):
    def run_pair(self, cache, image, *options):
        rust = subprocess.run(
            [str(BIN), "unified", str(cache), "--image", str(image), *options],
            text=True, capture_output=True)
        python = subprocess.run(
            [sys.executable, str(PYTHON), str(cache), "--image", str(image), *options],
            text=True, capture_output=True)
        self.assertEqual(rust.returncode, python.returncode, (rust.stderr, python.stderr))
        self.assertEqual(rust.stderr, python.stderr)
        rust_rows = [json.loads(line) for line in rust.stdout.splitlines()]
        python_rows = [json.loads(line) for line in python.stdout.splitlines()]
        self.assertEqual(rust_rows, python_rows)
        return rust, rust_rows

    def test_synthetic_valid_and_missing_class(self):
        with tempfile.TemporaryDirectory() as directory:
            cache, _ = synthetic_swift(directory)
            image = Path(directory) / "image"
            data = image_fixture()
            struct.pack_into("<I", data, 20, 232)
            struct.pack_into("<I", data, 36, 232)
            struct.pack_into("<I", data, 96, 2)
            struct.pack_into("<16s16sQQ", data, 184,
                             b"__objc_imageinfo", b"__DATA_CONST", 0x1450, 8)
            struct.pack_into("<Q", data, 0x290 + 32, 0)
            image.write_bytes(data)
            result, rows = self.run_pair(cache, image)
            self.assertEqual(result.returncode, 0)
            self.assertEqual(rows[-1]["kind"], "summary")
            self.assertEqual(rows[-1]["classes"], 1)

            symbols = Path(directory) / "symbols"
            symbols.write_bytes(symbol_image())
            result, rows = self.run_pair(cache, image, "--class", "Thing",
                                         "--symbol-image", str(symbols), "--symbol-image", str(symbols))
            self.assertEqual(result.returncode, 0)
            self.assertEqual(rows[0]["scope"], "class")
            default = subprocess.run([BIN, cache, "--image", image, "--class=Thing"],
                                     capture_output=True, text=True, check=True)
            self.assertEqual([json.loads(line) for line in default.stdout.splitlines()], rows)
            result, rows = self.run_pair(cache, image, "--class", "NotPresent")
            self.assertEqual(result.returncode, 1)
            self.assertEqual(rows, [])
            self.assertIn("class not found", result.stderr)

            # The synthetic tagged list resolves, but references a missing header-info entry.
            struct.pack_into("<Q", data, 0x290 + 32, 0x1281)
            image.write_bytes(data)
            result, rows = self.run_pair(cache, image)
            self.assertEqual(result.returncode, 1)
            self.assertEqual(rows[-1]["errors"], 1)
            record = next(row for row in rows if row["kind"] == "class")
            self.assertEqual(record["details"]["instance"]["methods"], {
                "context": "Thing.methods", "error": "header-info index out of range: 9"})

            # Fatal section failures follow already-written records and omit the summary.
            struct.pack_into("<I", data, 0x450, 1)
            image.write_bytes(data)
            result, rows = self.run_pair(cache, image)
            self.assertEqual(result.returncode, 1)
            self.assertEqual(rows[-1]["kind"], "class")
            self.assertIn("unsupported Objective-C image info version 1", result.stderr)

    def test_cache_filename_matches_inspection_command(self):
        with tempfile.TemporaryDirectory() as directory:
            cache, image = synthetic_swift(directory)
            data = bytearray(image.read_bytes())
            struct.pack_into("<I", data, 20, 232)
            struct.pack_into("<I", data, 36, 232)
            struct.pack_into("<I", data, 96, 2)
            struct.pack_into("<16s16sQQ", data, 184,
                             b"__objc_imageinfo", b"__DATA", 0x1220, 8)
            image.write_bytes(data)

            for name, options in (("sections", ("--image", str(image))),
                                  ("methods", (f"--image={image}",)),
                                  ("header-images", (f"--im={image}",)),
                                  ("unified", ("--image", str(image))),
                                  ("unified", (f"--im={image}",))):
                with self.subTest(name=name):
                    Path(directory, name).write_bytes(Path(cache).read_bytes())
                    Path(directory, name + ".01").write_bytes(Path(cache + ".01").read_bytes())
                    kwargs = dict(cwd=directory, capture_output=True, text=True)
                    python = subprocess.run([sys.executable, PYTHON, name, *options], **kwargs)
                    rust = subprocess.run([BIN, name, *options], **kwargs)
                    self.assertEqual(python.returncode, 0, python.stderr)
                    self.assertEqual((rust.returncode, rust.stderr), (python.returncode, python.stderr))
                    self.assertEqual(list(map(json.loads, rust.stdout.splitlines())),
                                     list(map(json.loads, python.stdout.splitlines())))

            explicit, expected = self.run_pair(cache, image)
            self.assertEqual(explicit.returncode, 0)
            for args in (("unified", "--image", image, cache),
                         ("unified", "unified", "--image", image)):
                result = subprocess.run([BIN, *args], cwd=directory, capture_output=True,
                                        text=True, check=True)
                self.assertEqual(list(map(json.loads, result.stdout.splitlines())), expected)

            inspection = subprocess.check_output([BIN, "sections", image], text=True)
            self.assertIn("__objc_stublist", inspection)

    def test_synthetic_stub_symbol_image(self):
        with tempfile.TemporaryDirectory() as directory:
            cache, image = synthetic_swift(directory)
            data = bytearray(image.read_bytes())
            struct.pack_into("<I", data, 20, 232)
            struct.pack_into("<I", data, 36, 232)
            struct.pack_into("<I", data, 96, 2)
            struct.pack_into("<16s16sQQ", data, 184,
                             b"__objc_imageinfo", b"__DATA", 0x1220, 8)
            image.write_bytes(data)
            symbols = Path(directory) / "symbols"
            data = symbol_image()
            struct.pack_into("<Q", data, 0x88, 0x2980)
            symbols.write_bytes(data)
            result, rows = self.run_pair(cache, image, "--symbol-image", str(symbols))
            self.assertEqual(result.returncode, 0)
            stub = next(row["metadata"] for row in rows if row["kind"] == "stub")
            self.assertEqual(stub["name"], "StubName")
            self.assertEqual(stub["descriptor_details"]["context_status"], "non_nominal")
            symbols.write_bytes(bytes(data).replace(b"StubName", b"Stub\xffame"))
            result, rows = self.run_pair(cache, image, "--symbol-image", str(symbols))
            self.assertEqual(result.returncode, 0)
            stub = next(row["metadata"] for row in rows if row["kind"] == "stub")
            self.assertEqual(stub["name"], "Stub\udcffame")
            symbols.write_bytes(b"not a Mach-O")
            result, rows = self.run_pair(cache, image, "--symbol-image", str(symbols))
            self.assertEqual((result.returncode, rows), (1, []))

    def test_missing_image_option(self):
        rust = subprocess.run([BIN, "unified", "cache"], capture_output=True, text=True)
        python = subprocess.run([sys.executable, PYTHON, "cache"], capture_output=True, text=True)
        self.assertEqual((rust.returncode, rust.stdout), (python.returncode, python.stdout))
        self.assertEqual(rust.stderr.rsplit("error: ", 1)[1], python.stderr.rsplit("error: ", 1)[1])

    def test_cli_edge_cases(self):
        for args in ((), ("cache", "--image"), ("cache", "--image", "x", "--bad", "extra"),
                     ("cache", "--im=x", "--cla", "-1"), ("--help",),
                     ("--help=extra",), ("cache", "--image", "x", "--", "extra")):
            with self.subTest(args=args):
                rust = subprocess.run([BIN, "unified", *args], capture_output=True, text=True)
                python = subprocess.run([sys.executable, PYTHON, *args], capture_output=True, text=True)
                self.assertEqual(
                    (rust.returncode, rust.stdout, rust.stderr),
                    (python.returncode, python.stdout.replace("unified.py", "objc-list"),
                     python.stderr.replace("unified.py", "objc-list")))

    def test_surrogateescaped_metadata_and_class_filter(self):
        with tempfile.TemporaryDirectory() as directory:
            cache, _ = synthetic_swift(directory)
            image = Path(directory) / "image"
            data = image_fixture()
            struct.pack_into("<I", data, 20, 232)
            struct.pack_into("<I", data, 36, 232)
            struct.pack_into("<I", data, 96, 2)
            struct.pack_into("<16s16sQQ", data, 184,
                             b"__objc_imageinfo", b"__DATA_CONST", 0x1450, 8)
            struct.pack_into("<Q", data, 0x290 + 32, 0)
            name = b"T\xff" + "\U000f007f\U000f0080".encode() + b"\xe2\x82"
            data[0x350:0x350 + len(name) + 1] = name + b"\0"
            image.write_bytes(data)
            cache_path = Path(cache)
            main = bytearray(cache_path.read_bytes())
            main[0x881] = 0x80
            cache_path.write_bytes(main)
            for options in ((), (b"--class=" + name,)):
                result, rows = self.run_pair(cache, image, *options)
                self.assertEqual(result.returncode, 0)
                record = next(row for row in rows if row["kind"] == "class")
                self.assertEqual(record["metadata"]["name"], name.decode(errors="surrogateescape"))
                self.assertEqual(rows[1]["paths"][0], "/\udc80riginal")
            result, rows = self.run_pair(cache, image, b"--class=missing\xff")
            self.assertEqual((result.returncode, rows), (1, []))
            self.assertIn(r"missing\udcff", result.stderr)

    def test_missing_cache_diagnostic(self):
        with tempfile.TemporaryDirectory() as directory:
            image = Path(directory) / "image"
            image.write_bytes(image_fixture())
            missing = Path(directory) / "does-not-exist"
            result, rows = self.run_pair(missing, image)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(rows, [])
            self.assertTrue(result.stderr.startswith("error:"))

    def test_synthetic_invalid_image_diagnostic(self):
        with tempfile.TemporaryDirectory() as directory:
            cache = category_fixture(directory)
            image = Path(directory) / "bad-image"
            image.write_bytes(b"not a Mach-O")
            result, rows = self.run_pair(cache, image)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(rows, [])
            self.assertTrue(result.stderr.startswith("error:"))

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_IMAGE"),
                         "set Tahoe cache and extracted AppKit image")
    def test_tahoe_appkit(self):
        self.assertEqual(self.run_pair(os.environ["OBJC_TEST_CACHE"],
                                       os.environ["OBJC_TEST_IMAGE"])[0].returncode, 0)
        result, rows = self.run_pair(os.environ["OBJC_TEST_CACHE"],
                                     os.environ["OBJC_TEST_IMAGE"], "--class", "NSApplication")
        self.assertEqual(result.returncode, 0)
        self.assertEqual(rows[-1]["classes"], 1)
        self.assertFalse(any(row["kind"] in {"literal", "collection", "number", "reference"}
                             for row in rows))

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE") and os.getenv("OBJC_TEST_GROUP_IMAGE"),
                         "set Tahoe cache and extracted GroupActivities image")
    def test_tahoe_groupactivities(self):
        self.assertEqual(self.run_pair(os.environ["OBJC_TEST_CACHE"],
                                       os.environ["OBJC_TEST_GROUP_IMAGE"])[0].returncode, 0)


if __name__ == "__main__":
    unittest.main()
