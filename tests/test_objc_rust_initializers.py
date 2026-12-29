# SPDX-License-Identifier: MIT
"""Verify function slot order and unslid targets on extracted and cached images."""
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

from test_objc_methods import CacheSet, split_cache
from test_objc_rust_methods import BIN
from images import image_paths
from stub_survey import cache_sections


def fixture(pointer_slot):
    sections = [
        (b"__TEXT", b"constructors", 0x2940, 12, 0x16),
        (b"__DATA", b"__objc_init_func", pointer_slot, 16, 0),
        (b"__TEXT", b"__objc_init_offs", 0x294c, 4, 0),
        (b"__DATA", b"__objc_term_func", 0x2990, 8, 0),
        (b"__DATA", b"standard", 0x2998, 8, 0x09),
        (b"__DATA", b"standard_term", 0x29a0, 8, 0x0a),
    ]
    # Two LC_ROUTINES_64 commands in load-command order.
    routines = [(0x29a0, 0x100), (0x29c0, 0x200)]
    data = bytearray(0x400)
    segment_size = 72 + 80 * len(sections)
    size = segment_size + 72 * len(routines)
    struct.pack_into("<I", data, 0, 0xfeedfacf)
    struct.pack_into("<II", data, 16, 1 + len(routines), size)
    struct.pack_into("<II16sQQQQiiII", data, 32, 0x19, segment_size, b"__TEXT",
                     0x2600, len(data), 0, len(data), 5, 5, len(sections), 0)
    for i, (target, module) in enumerate(routines):
        struct.pack_into("<IIQQ", data, 32 + segment_size + 72 * i,
                         0x1a, 72, target, module)
    for i, (segment, name, address, length, flags) in enumerate(sections):
        at = 104 + 80 * i
        struct.pack_into("<16s16sQQ", data, at, name, segment, address, length)
        struct.pack_into("<I", data, at + 64, flags)
    struct.pack_into("<3I", data, 0x340, 0x340, 0x360, 0x340)
    struct.pack_into("<I", data, 0x34c, 0)
    struct.pack_into("<5Q", data, 0x360, 0x2940, 0, 0x2960, 0x2970, 0x2980)
    struct.pack_into("<3Q", data, 0x390, 0x2960, 0x2970, 0x2980)
    return data


@unittest.skipUnless(BIN.exists(), "build Rust release binary")
class InitializerTests(unittest.TestCase):
    def test_extracted_and_split_cache(self):
        with tempfile.TemporaryDirectory() as directory:
            image = Path(directory, "image")
            image.write_bytes(fixture(0x2960))
            extracted = json.loads(subprocess.check_output([BIN, "initializers", image]))
            routines = extracted["routines"]
            sections = extracted["sections"]
            self.assertEqual(routines, [
                {"kind": "routine_initializer", "encoding": "absolute_address",
                 "command": "LC_ROUTINES_64", "command_address": hex(0x2600 + 32 + (72 + 80 * 6) + 72 * index),
                 "raw": hex(target), "address": hex(target), "init_module": hex(module)}
                for index, (target, module) in enumerate(((0x29a0, 0x100), (0x29c0, 0x200)))
            ])
            self.assertEqual([row["kind"] for row in sections], [
                "initializer", "objc_initializer", "objc_initializer", "objc_terminator",
                "initializer", "terminator",
            ])
            self.assertEqual(sections[0]["slots"], [
                {"slot_address": hex(0x2940 + index * 4), "raw": hex(offset),
                 "address": hex(0x2600 + offset)}
                for index, offset in enumerate((0x340, 0x360, 0x340))
            ])
            self.assertEqual(sections[1]["slots"], [
                {"slot_address": "0x2960", "raw": "0x2940", "address": "0x2940"},
                {"slot_address": "0x2968", "raw": "0x0", "address": None},
            ])
            self.assertEqual(sections[2]["slots"][0]["address"], "0x2600")
            self.assertEqual([section["slots"][0]["address"] for section in sections[3:]],
                             ["0x2960", "0x2970", "0x2980"])

            cache_path = split_cache(directory)
            main = bytearray(cache_path.read_bytes())
            struct.pack_into("<QQ", main, 0x88, 0x800, 1)
            struct.pack_into("<QII", main, 0x810, 0x2600, 0x400, 0x880)
            main[0x880:0x88d] = b"/initializer\0"
            cache_path.write_bytes(main)
            sub_path = cache_path.with_name("cache.01")
            subcache = bytearray(sub_path.read_bytes())
            subcache[0x600:0xa00] = fixture(0x1600)
            sub_path.write_bytes(subcache)
            survey = json.loads(subprocess.check_output(
                [BIN, "initializer-survey", cache_path, "/initializer"]))
            self.assertEqual(len(survey), 1)
            cached = survey[0]["sections"]
            self.assertEqual(survey[0]["routines"], [
                {**routine, "command_address": hex(0x2600 + 32 + (72 + 80 * 6) + 72 * index)}
                for index, routine in enumerate(extracted["routines"])
            ])
            self.assertEqual(cached[0], sections[0])
            self.assertEqual(cached[2:], sections[2:])
            with CacheSet(str(cache_path)) as cache:
                self.assertEqual(cached[1]["slots"], [
                    {"slot_address": hex(slot), "raw": hex(cache.unpack("<Q", slot)[0]),
                     "address": hex(cache.pointer(slot)) if cache.pointer(slot) else None}
                    for slot in (0x1600, 0x1608)
                ])
            self.assertEqual(cached[1]["slots"][0]["address"], "0x1310")

            malformed = fixture(0x2960)
            struct.pack_into("<Q", malformed, 104 + 40, 11)
            image.write_bytes(malformed)
            result = subprocess.run([BIN, "initializers", image], capture_output=True)
            self.assertEqual(result.returncode, 1)
            self.assertIn(b"invalid function table size or alignment", result.stderr)

    @unittest.skipUnless(os.getenv("OBJC_TEST_CACHE"), "set Tahoe cache path")
    def test_tahoe_all_initializer_slots(self):
        path = os.environ["OBJC_TEST_CACHE"]
        actual = json.loads(subprocess.check_output([BIN, "initializer-survey", path]))
        expected = []
        with CacheSet(path) as cache:
            for header, names in image_paths(cache).items():
                routines = []
                cmd_offset = 0
                command_count, command_bytes = cache.unpack("<II", header + 16)
                commands = cache.read(header + 32, command_bytes)
                for _ in range(command_count):
                    cmd, size = struct.unpack_from("<II", commands, cmd_offset)
                    if cmd == 0x1a:
                        target, module = struct.unpack_from("<QQ", commands, cmd_offset + 8)
                        routines.append({
                            "kind": "routine_initializer", "encoding": "absolute_address",
                            "command": "LC_ROUTINES_64",
                            "command_address": hex(header + 32 + cmd_offset),
                            "raw": hex(target), "address": hex(target),
                            "init_module": hex(module),
                        })
                    cmd_offset += size
                sections = []
                for segment, name, address, size in cache_sections(cache, header):
                    if name not in (b"__init_offsets", b"__objc_init_offs"):
                        continue
                    offsets = cache.unpack(f"<{size // 4}I", address)
                    sections.append({
                        "kind": "objc_initializer" if name == b"__objc_init_offs" else "initializer",
                        "encoding": "image_offset", "section": (segment + b"," + name).decode(),
                        "address": hex(address),
                        "slots": [{"slot_address": hex(address + 4 * index), "raw": hex(offset),
                                   "address": hex(header + offset)}
                                  for index, offset in enumerate(offsets)],
                    })
                if sections or routines:
                    expected.append({"image_address": hex(header), "paths": names,
                                     "routines": routines, "sections": sections})
        self.assertEqual(actual, expected)
        libobjc = next(row for row in actual if "/usr/lib/libobjc.A.dylib" in row["paths"])
        self.assertEqual(libobjc["sections"][0]["kind"], "objc_initializer")
        self.assertEqual(libobjc["sections"][0]["slots"], [])


if __name__ == "__main__":
    unittest.main()
