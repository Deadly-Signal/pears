# SPDX-License-Identifier: MIT
"""Cache-wide Objective-C backing-pool completeness audit test."""
import json
import os
import subprocess
import unittest

from test_objc_rust_methods import BIN, CacheSet
from images import image_paths
from stub_survey import cache_sections

BACKING_POOLS = {
    b"__objc_const", b"__objc_data", b"__objc_ivar", b"__objc_methlist",
    b"__objc_classname", b"__objc_methname", b"__objc_methtype",
    b"__objc_arraydata", b"__objc_databytes",
}


@unittest.skipUnless(
    BIN.exists() and os.getenv("OBJC_TEST_CACHE"),
    "requires Rust binary and OBJC_TEST_CACHE",
)
class PoolAuditTests(unittest.TestCase):
    def test_all_objc_pool_bytes_accounted(self):
        path = os.environ["OBJC_TEST_CACHE"]
        report = json.loads(subprocess.check_output([BIN, "objc-pool-audit", path]))
        self.assertEqual(report["errors"], [])
        self.assertEqual(len(report["findings"]), 0, report["findings"][:5])
        totals = report["totals"]
        self.assertEqual(totals["unreferenced_nonzero_bytes"], 0)
        self.assertEqual(totals["foreign_swift_metadata_unvalidated_gaps"], 0)
        evidence = report["foreign_swift_evidence_counts"]
        self.assertEqual(sum(evidence.values()), totals["foreign_swift_metadata_gaps"])
        self.assertEqual(
            totals["foreign_swift_metadata_validated_gaps"],
            totals["foreign_swift_metadata_gaps"],
        )
        for kind in ("swift_class_extent", "swift_resilient_class_pattern",
                     "swift_specialization_template"):
            self.assertGreater(evidence[kind], 0)
        self.assertGreater(totals["referenced_bytes"], 0)
        self.assertGreater(totals["salvaged_unreachable_bytes"], 0)
        # Only shared ObjC/Swift metadata sections may contain foreign bytes.
        for name, family in report["families"].items():
            if name in ("__objc_const", "__objc_data"):
                self.assertEqual(family["unreferenced_nonzero_bytes"], 0)
            else:
                self.assertEqual(family["foreign_swift_metadata_bytes"], 0)
        self.assertGreater(totals["foreign_swift_metadata_bytes"], 0)
        # Independently sum backing-pool section sizes from the cache.
        expected_bytes = {}
        count = 0
        with CacheSet(path) as cache:
            for image in image_paths(cache):
                for segment, name, start, size in cache_sections(cache, image):
                    if size and name in BACKING_POOLS:
                        expected_bytes[name.decode()] = (
                            expected_bytes.get(name.decode(), 0) + size
                        )
                        count += 1
        self.assertEqual(totals["sections"], count)
        self.assertEqual(totals["bytes"], sum(expected_bytes.values()))
        for name, size in expected_bytes.items():
            self.assertEqual(report["families"][name]["bytes"], size)
        # Every byte is referenced, salvaged unreachable, zero padding, or
        # classified foreign Swift metadata.
        for family in report["families"].values():
            self.assertEqual(
                family["bytes"],
                family["referenced_bytes"]
                + family["salvaged_unreachable_bytes"]
                + family["unreferenced_zero_bytes"]
                + family["unreferenced_nonzero_bytes"]
                + family["foreign_swift_metadata_bytes"],
            )


if __name__ == "__main__":
    unittest.main()
