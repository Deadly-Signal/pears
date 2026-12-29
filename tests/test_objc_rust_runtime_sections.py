# SPDX-License-Identifier: MIT
"""Compare runtime-section words and pointer fixups with independent readers."""
import json
import os
import struct
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import image_paths
from stub_survey import cache_sections


@unittest.skipUnless(BIN.exists() and os.getenv("OBJC_TEST_CACHE"), "requires Rust binary and cache")
class RuntimeSectionsTests(unittest.TestCase):
    def test_tahoe_runtime_sections(self):
        path = os.environ["OBJC_TEST_CACHE"]
        actual = json.loads(subprocess.check_output([BIN, "objc-runtime-sections", path]))
        with CacheSet(path) as cache:
            header, paths = next((address, names) for address, names in image_paths(cache).items()
                                 if "/usr/lib/libobjc.A.dylib" in names)
            expected = []
            for segment, name, address, size in cache_sections(cache, header):
                if name not in (b"__objc_scoffs", b"__objc_msg_break", b"__objc_opt_ptrs"):
                    continue
                words = []
                for offset in range(0, size, 8):
                    slot = address + offset
                    raw, = cache.unpack("<Q", slot)
                    is_pointer = (name == b"__objc_opt_ptrs" or
                                  name == b"__objc_msg_break" and offset % 16 == 0)
                    words.append({"slot_address": hex(slot), "raw": hex(raw),
                                  "resolved_pointer": hex(cache.pointer(slot)) if is_pointer else None,
                                  "role": ("protocol_class" if name == b"__objc_opt_ptrs" and offset == 0
                                           else "instruction_address" if name == b"__objc_msg_break" and offset % 16 == 0
                                           else "breakpoint_type" if name == b"__objc_msg_break"
                                           else None)})
                record = {"section": name.decode(), "segment": segment.decode(),
                          "address": hex(address), "words": words}
                if name == b"__objc_msg_break":
                    entries = []
                    terminated = False
                    trailing = None
                    for i in range(0, len(words), 2):
                        target = int(words[i]["resolved_pointer"], 16)
                        if not target:
                            terminated = True
                            trailing = (len(words) - i - 2) // 2
                            break
                        kind = int(words[i + 1]["raw"], 16)
                        entries.append({"slot_address": words[i]["slot_address"],
                                        "instruction_address": hex(target), "type": kind,
                                        "type_name": {1: "enter", 2: "fast_exit",
                                                      3: "slow_exit", 4: "nil_exit"}.get(kind)})
                    record["breakpoints"] = {"entries": entries, "terminated": terminated,
                                             "trailing_pairs": trailing}
                expected.append(record)
        self.assertEqual(actual, {"image_address": hex(header), "paths": paths, "sections": expected})
        self.assertEqual({row["section"] for row in expected},
                         {"__objc_scoffs", "__objc_msg_break", "__objc_opt_ptrs"})
        protocol_class = next(row for row in expected if row["section"] == "__objc_opt_ptrs")["words"][0]
        lines = subprocess.check_output([BIN, "objc-optimization", path, "class"]).splitlines()
        match = next(row for row in map(json.loads, lines)
                     if row.get("kind") == "optimization_entry" and row["name"] == "Protocol")
        self.assertIn(protocol_class["resolved_pointer"], [target["address"] for target in match["targets"]])
