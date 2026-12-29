# SPDX-License-Identifier: MIT
"""Independent section-size checks for the cache-wide root-slot baseline."""
from collections import Counter
import json
import os
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import image_paths
from stub_survey import cache_sections, survey
from categories import category_record

ROOTS = {
    b"__objc_classlist", b"__objc_nlclslist", b"__objc_catlist", b"__objc_nlcatlist",
    b"__objc_catlist2", b"__objc_protolist", b"__objc_stublist", b"__objc_selrefs",
    b"__objc_classrefs", b"__objc_superrefs", b"__objc_protorefs",
}


@unittest.skipUnless(BIN.exists() and os.getenv("OBJC_TEST_CACHE"), "requires Rust binary and cache")
class CoverageTests(unittest.TestCase):
    @unittest.skipUnless(os.getenv("OBJC_TEST_AUDIODSPGRAPH_IMAGE"), "set extracted AudioDSPGraph")
    def test_audiodspgraph_category_target_hint(self):
        path = os.environ["OBJC_TEST_CACHE"]
        image = os.environ["OBJC_TEST_AUDIODSPGRAPH_IMAGE"]
        report = json.loads(subprocess.check_output([BIN, "categories", path, image]))
        row = next(r for r in report["categories"] if r["name"] == "CADSPGraphThreadCounterProfiler")
        hint = row.pop("intended_class_target")
        row.pop("sections")
        with CacheSet(path) as cache:
            target = cache.pointer(0x7ffb42c74630)
            self.assertEqual(cache.pointer(target + 8), 0)
            self.assertEqual(row, category_record(
                cache, target, report["image_info"]["has_category_class_properties"]))
        self.assertEqual(hint, {
            "name": "RPBHost", "source": "objc_category_symbol",
            "symbol": "__OBJC_$_CATEGORY_RPBHost_$_CADSPGraphThreadCounterProfiler",
        })

    def test_semantic_outcomes(self):
        path = os.environ["OBJC_TEST_CACHE"]
        report = json.loads(subprocess.check_output([BIN, "objc-coverage", path, "--semantic"]))
        self.assertEqual(report["errors"], [])
        counts = report["nested"]["counts"]
        tokens = report["nested"]["unknown_tokens"]
        self.assertEqual(len(tokens), sum(
            issues.get("unknown_token", 0)
            for issues in report["nested"]["first_issues"].values()))
        for row in tokens:
            self.assertEqual(row["issues"][0]["code"], "unknown_token")
            self.assertTrue(row["raw"])
            self.assertTrue(row["source"])
        for family in ("method", "extended_method", "property", "ivar"):
            self.assertGreater(counts[family]["ok"], 0)
            for status in ("unknown", "invalid", "truncated"):
                issues = report["nested"]["first_issues"].get(f"{family}:{status}", {})
                self.assertEqual(sum(issues.values()), counts[family].get(status, 0))
        classes = sum(report["sections"][key]["slots"] for key in
                      ("__objc_classlist", "__objc_nlclslist"))
        for family in ("strong_layout", "weak_layout"):
            self.assertEqual(sum(counts[family].values()), classes)
            self.assertLessEqual(set(counts[family]), {"ok", "absent"})
        literal_strides = {
            b"__objc_intobj": 24, b"__objc_floatobj": 16, b"__objc_doubleobj": 16,
            b"__objc_arrayobj": 24, b"__objc_dictobj": 40,
            b"__objc_dataobj": 24, b"__objc_dateobj": 16,
        }
        literal_expected = Counter()
        self.assertEqual(report["literal_headers"]["findings"], [])
        for name, row in report["sections"].items():
            self.assertEqual(sum(row["semantic"].values()), row["readable_targets"], name)
            self.assertNotIn("failed", row["semantic"], name)
        with CacheSet(path) as cache:
            reference = survey(cache)
            findings = report["semantic_findings"]
            self.assertEqual({r["slot"]: r["detail"] for r in findings
                              if r["section"] == "__objc_stublist"},
                             {r["slot"]: r["descriptor_details"] for r in reference["findings"]})
            # Independently enumerate missing category targets, including
            # their nested lists and size-gated class property fields.
            expected = {}
            for header in image_paths(cache):
                sections = list(cache_sections(cache, header))
                for segment, name, address, size in sections:
                    if segment.startswith(b"__DATA") and name in literal_strides:
                        self.assertEqual(size % literal_strides[name], 0)
                        literal_expected[name.decode()] += size // literal_strides[name]
                    if not segment.startswith(b"__DATA") or name not in (b"__objc_catlist", b"__objc_nlcatlist"):
                        continue
                    for slot in range(address, address + size, 8):
                        target = cache.pointer(slot)
                        if not cache.pointer(target + 8):
                            info = next(a for _, n, a, _ in sections if n == b"__objc_imageinfo")
                            flags, = cache.unpack("<I", info + 4)
                            expected[hex(slot)] = category_record(cache, target, bool(flags & 64))
            self.assertEqual({r["slot"]: r["detail"] for r in findings
                              if r["status"] == "null_class_target"}, expected)
        self.assertEqual(report["literal_headers"]["counts"],
                         {name: {"records": count, "valid_headers": count}
                          for name, count in literal_expected.items()})
        self.assertEqual(report["literal_headers"]["checked_vectors"],
                         literal_expected["__objc_arrayobj"] + 2 * literal_expected["__objc_dictobj"])
        self.assertGreater(report["literal_headers"]["checked_pointer_slots"], 0)
        self.assertGreater(report["literal_headers"]["checked_data_bytes"], 0)

    def test_independent_section_counts(self):
        path = os.environ["OBJC_TEST_CACHE"]
        actual = json.loads(subprocess.check_output([BIN, "objc-coverage", path]))
        slots = Counter()
        sections = Counter()
        census_sections = Counter()
        census_bytes = Counter()
        with CacheSet(path) as cache:
            paths = image_paths(cache)
            for header in paths:
                for segment, name, address, size in cache_sections(cache, header):
                    if name.startswith(b"__objc_"):
                        key = (segment.decode(), name.decode())
                        census_sections[key] += 1
                        census_bytes[key] += size
                    if segment.startswith(b"__DATA") and name in ROOTS:
                        sections[name.decode()] += 1
                        self.assertEqual(size % 8, 0)
                        slots[name.decode()] += size // 8
            self.assertEqual(actual["image_count"], len(paths))
        self.assertEqual(set(actual["sections"]), set(slots))
        for name, count in actual["sections"].items():
            self.assertEqual(count["sections"], sections[name])
            self.assertEqual(count["slots"], slots[name])
            self.assertLessEqual(count["readable_targets"], count["nonnull"])
            self.assertEqual(count["slots"], count["null"] + count["readable_targets"] + count["unreadable"])
        self.assertEqual(actual["errors"], [])
        census = actual["section_census"]
        self.assertEqual(census["unclassified"], [])
        self.assertEqual(len(census["families"]), len(census_sections))
        self.assertEqual({(r["segment"], r["name"]): (r["sections"], r["bytes"])
                          for r in census["families"]},
                         {key: (count, census_bytes[key]) for key, count in census_sections.items()})
