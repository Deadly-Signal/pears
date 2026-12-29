# SPDX-License-Identifier: MIT
"""Compare native inventory core fields to the Python reference."""
import os
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "tools/objc-list"), str(ROOT / "tests")]
from inventory import inventory
from macho import MachO
from test_objc_inventory import image_fixture

BIN = ROOT / "tools/objc-list-rs/target/release/objc-list"


def hx(value):
    return format(int(value, 16) if value else 0, "x")


def text(value):
    return value.encode("utf-8", "surrogateescape").hex() if value is not None else "-"


def side(c):
    return [hx(c[k]) for k in ("address", "isa_address", "superclass_address", "ro_address")] + [
        str(c[k]) for k in ("flags", "instance_start", "instance_size")] + [text(c["name"])] + [
        hx(c[k]) for k in ("methods_address", "protocols_address", "ivars_address", "properties_address")]


def expected(data):
    rows = []
    for c in inventory(MachO(data))["classes"]:
        slots = ",".join(s["section"] + ":" + hx(s["slot_address"]) for s in c["class_list_slots"])
        rows.append(["class"] + side(c) + [slots])
        rows.append(["meta", hx(c["address"])] + side(c["metaclass"]))
        for i in c["ivars"]:
            rows.append(["ivar", hx(c["address"]), text(i["name"]), text(i["type"]),
                         str(i["offset"]) if i["offset"] is not None else "-",
                         str(i["alignment_log2"]), str(i["size"])])
    return rows


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class RustInventoryTests(unittest.TestCase):
    def compare(self, path):
        actual = subprocess.check_output([BIN, "inventory", path], text=True).splitlines()
        self.assertEqual([line.split("\t") for line in actual], expected(Path(path).read_bytes()))
        data = Path(path).read_bytes()
        actual_json = json.loads(subprocess.check_output([BIN, "inventory-json", path]))
        self.assertEqual(actual_json, inventory(MachO(data)))

    def test_synthetic(self):
        with tempfile.NamedTemporaryFile() as file:
            file.write(image_fixture())
            file.flush()
            self.compare(file.name)

    @unittest.skipUnless(os.getenv("OBJC_TEST_IMAGE"), "set extracted AppKit image")
    def test_appkit(self):
        self.compare(os.environ["OBJC_TEST_IMAGE"])

    @unittest.skipUnless(os.getenv("OBJC_TEST_FOUNDATION_IMAGE"), "set extracted Foundation image")
    def test_foundation(self):
        self.compare(os.environ["OBJC_TEST_FOUNDATION_IMAGE"])


if __name__ == "__main__":
    unittest.main()
