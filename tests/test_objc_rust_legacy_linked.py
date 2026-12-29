# SPDX-License-Identifier: MIT
"""SDK-free x86-64 Mach-O fixtures for legacy Objective-C metadata."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

from test_objc_rust_methods import BIN


CLANG = os.environ.get("CLANG") or shutil.which("clang")
LD64 = (
    os.environ.get("LD64")
    or shutil.which("ld64.lld")
    or shutil.which("ld64.lld-19")
    or shutil.which("ld64")
    or (shutil.which("ld") if sys.platform == "darwin" else None)
)

# These selectors use message references under Clang's mixed dispatch. A local
# stub supplies the messenger symbol so the linker writes an on-disk address.
SOURCE = """
__attribute__((objc_root_class))
@interface Receiver
- (id)alloc;
- (id)retain;
@end

void objc_msgSend_fixup(void) {}

struct duplicate_class {
    unsigned int version;
    unsigned int flags;
    char name[64];
};

static const struct duplicate_class expected = {0, 1, "FixtureClass"};
static const struct duplicate_class fixed_width = {
    2, 0x80, "ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ"
             "ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ"
};

__attribute__((used, section("__DATA,__objc_dupclass")))
static const struct duplicate_class *const duplicates[] = {
    &expected, &fixed_width, 0
};

int main(int argc, char **argv) {
    Receiver *receiver = (Receiver *)argv;
    [receiver alloc];
    [receiver retain];
    return argc;
}
"""


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
@unittest.skipUnless(CLANG and LD64, "clang and ld64 are required for linked legacy fixtures")
class LinkedLegacyMetadataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        directory = Path(cls.enterClassContext(tempfile.TemporaryDirectory()))
        source = directory / "legacy.m"
        obj = directory / "legacy.o"
        cls.image = directory / "legacy"
        source.write_text(SOURCE)
        subprocess.run([
            CLANG, "-target", "x86_64-apple-macos10.6", "-fno-autolink",
            "-Xclang", "-fobjc-dispatch-method=mixed", "-c", source, "-o", obj,
        ], check=True)
        # Classic rebases keep local pointers readable without running dyld.
        subprocess.run([
            LD64, "-arch", "x86_64", "-platform_version", "macos", "10.6", "10.6",
            "-e", "_main", "-no_fixup_chains", "-o", cls.image, obj,
        ], check=True)

    def test_clang_message_references(self):
        result = json.loads(subprocess.check_output([BIN, "legacy-metadata", self.image]))
        rows = result["message_references"]
        self.assertCountEqual([row["selector_name"] for row in rows], ["alloc", "retain"])
        self.assertEqual(int(rows[1]["slot_address"], 16) - int(rows[0]["slot_address"], 16), 16)
        self.assertNotEqual(rows[0]["messenger"], "0x0")
        self.assertEqual(rows[0]["messenger"], rows[1]["messenger"])
        self.assertNotEqual(rows[0]["selector"], rows[1]["selector"])

    def test_duplicate_class_linker_set(self):
        sections = json.loads(subprocess.check_output([BIN, "duplicate-classes", self.image]))
        self.assertEqual(len(sections), 1)
        section = sections[0]
        self.assertEqual(section["section"], "__DATA,__objc_dupclass")
        address = int(section["address"], 16)
        rows = section["entries"]
        self.assertEqual([int(row["slot_address"], 16) for row in rows],
                         [address, address + 8, address + 16])
        self.assertEqual(rows[0]["record"], {
            "address": rows[0]["target"], "version": 0, "flags": 1,
            "name": "FixtureClass", "name_terminated": True,
        })
        self.assertEqual(rows[1]["record"], {
            "address": rows[1]["target"], "version": 2, "flags": 0x80,
            "name": "Z" * 64, "name_terminated": False,
        })
        self.assertEqual(rows[2]["target"], "0x0")
        self.assertIsNone(rows[2]["record"])
