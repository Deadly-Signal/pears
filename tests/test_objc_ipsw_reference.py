# SPDX-License-Identifier: MIT
"""Optional independent ipsw comparison against Rust Objective-C inventory.

Set OBJC_TEST_CACHE and OBJC_TEST_IMAGE (the extracted AppKit fixture) to run.
The wide test compares all AppKit class addresses, method implementation
addresses and ivar offsets. The extraction test verifies that an image
extracted by `ipsw dyld extract --objc` yields the same structured JSONL as
the existing dsc-extract fixture.
"""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

from test_objc_rust_methods import BIN


IPSW = os.environ.get("IPSW") or shutil.which("ipsw")
CACHE = os.environ.get("OBJC_TEST_CACHE")
IMAGE = os.environ.get("OBJC_TEST_IMAGE")
APPKIT = "/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit"


@unittest.skipUnless(
    IPSW and CACHE and IMAGE and Path(IMAGE).is_file() and BIN.exists(),
    "requires ipsw, OBJC_TEST_CACHE, OBJC_TEST_IMAGE, and the Rust release binary",
)
class IpswReferenceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._rust = None
        cls._dump = None

    @classmethod
    def rust_rows(cls):
        if cls._rust is None:
            result = subprocess.run(
                [BIN, CACHE, "--image", IMAGE],
                check=True, capture_output=True, text=True,
            )
            cls._rust = [json.loads(line) for line in result.stdout.splitlines()]
        return cls._rust

    @classmethod
    def appkit_dump(cls):
        if cls._dump is None:
            cls._dump = subprocess.run(
                [IPSW, "--no-color", "-V", "class-dump", CACHE, APPKIT,
                 "--re"],
                check=True, capture_output=True, text=True,
            ).stdout.splitlines()
        return cls._dump

    @staticmethod
    def parse_dump(lines):
        blocks = {}
        current = None
        for index, line in enumerate(lines):
            match = re.match(r"^@interface (\w+) : ", line)
            if match:
                current = match.group(1)
                addr = re.search(r"// (0x[0-9a-f]+)", line)
                blocks[current] = {
                    "address": addr.group(1) if addr else None,
                    "methods": set(),
                    "ivars": {},
                }
            elif line.startswith(("@interface ", "@protocol ", "@implementation ")):
                current = None
            if current is None:
                continue
            if line.startswith("// 0x") and index + 1 < len(lines):
                if lines[index + 1][:2] in ("- ", "+ "):
                    blocks[current]["methods"].add(line[3:].strip())
            else:
                ivar = re.match(
                    r"^\s+.*?[\s*]([\w$]+);\s+//\s+\+0x[0-9a-f]+\s+"
                    r"(0x[0-9a-f]+)\s*$", line,
                )
                if ivar:
                    blocks[current]["ivars"][ivar.group(1)] = int(
                        ivar.group(2), 16)
        return blocks

    def test_nsapplication_class_addresses_and_selected_members(self):
        record = next(
            row for row in self.rust_rows()
            if row["kind"] == "class"
            and row["metadata"]["name"] == "NSApplication"
        )
        dump = subprocess.run(
            [IPSW, "--no-color", "-V", "class-dump", CACHE, APPKIT,
             "--class", "^NSApplication$", "--re"],
            check=True, capture_output=True, text=True,
        ).stdout
        metadata = record["metadata"]
        self.assertRegex(
            dump, r"(?m)^@interface NSApplication : NSResponder\b.*// "
            + re.escape(metadata["address"]) + r"\s*$",
        )
        for name in ("_keyWindow", "_mainWindow", "_delegate"):
            ivar = next(item for item in metadata["ivars"] if item["name"] == name)
            self.assertRegex(
                dump, r"(?m)^.*\b" + re.escape(name)
                + r";.*// \+0x[0-9a-f]+\s+" + hex(ivar["offset"]) + r"\s*$",
            )
        for side, selector in (("class", "sharedApplication"), ("instance", "run")):
            methods = (
                method
                for group in record["details"][side]["methods"]["lists"]
                for method in group["methods"]
            )
            method = next(m for m in methods if m["selector"] == selector)
            self.assertRegex(
                dump, r"(?m)^// " + re.escape(method["implementation"])
                + r"\s*\n[+-] \([^)]*\)" + re.escape(selector) + r";",
            )

    def test_appkit_wide_classes_methods_and_ivars(self):
        rows = self.rust_rows()
        classes = {
            row["metadata"]["name"]: row
            for row in rows if row["kind"] == "class"
        }
        blocks = self.parse_dump(self.appkit_dump())
        self.assertEqual(len(blocks), len(classes))
        for name, record in classes.items():
            block = blocks.get(name)
            self.assertIsNotNone(block, name)
            self.assertEqual(block["address"], record["metadata"]["address"], name)
            rust_methods = set()
            for side in ("instance", "class"):
                for group in record["details"][side]["methods"]["lists"]:
                    for method in group["methods"]:
                        rust_methods.add(method["implementation"])
            # ipsw omits some category-contributed lists; Rust must be a superset.
            self.assertTrue(block["methods"] <= rust_methods, name)
            for ivar in record["metadata"]["ivars"]:
                ivar_name = ivar.get("name")
                if ivar_name in block["ivars"]:
                    self.assertEqual(
                        block["ivars"][ivar_name], ivar["offset"],
                        f"{name}.{ivar_name}",
                    )

    def test_ipsw_extracted_appkit_matches_inventory(self):
        with tempfile.TemporaryDirectory(prefix="pears-ipsw-") as tmp:
            subprocess.run(
                [IPSW, "dyld", "extract", CACHE, APPKIT, "--objc",
                 "--force", "-o", tmp],
                check=True, capture_output=True, text=True,
            )
            extracted = Path(tmp) / "AppKit"
            self.assertTrue(extracted.is_file())
            baseline = subprocess.run(
                [BIN, CACHE, "--image", IMAGE],
                check=True, capture_output=True, text=True,
            ).stdout
            reworked = subprocess.run(
                [BIN, CACHE, "--image", str(extracted)],
                check=True, capture_output=True, text=True,
            ).stdout
            self.assertEqual(reworked, baseline)


if __name__ == "__main__":
    unittest.main()
