#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""End-to-end unified inventory tests using a synthetic split cache."""

import io
import json
import os
import pathlib
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
sys.path.insert(0, str(ROOT / "tests"))
from cache import CacheSet  # noqa: E402
from macho import MachO  # noqa: E402
from test_objc_categories import FakeImage, category_fixture  # noqa: E402
from categories import category_record  # noqa: E402
from unified import emit_inventory  # noqa: E402


def mock_class(method="0x2a00"):
    side = {"methods_address": method, "protocols_address": "0x1721",
            "properties_address": "0x1701"}
    meta = {"methods_address": None, "protocols_address": None,
            "properties_address": None}
    return {"name": "OtherClass", "address": "0x2b00", **side, "metaclass": meta}


class UnifiedTests(unittest.TestCase):
    def run_generic_fixture(self, class_filter=None, failure=False):
        contexts = [
            {"address": "0x1000", "kind": "module", "generic": False},
            {"address": "0x1100", "kind": "class", "generic": True},
            {"address": "0x1200", "kind": "struct", "generic": True},
            {"address": "0x1300", "kind": "class", "generic": False},
        ]

        def category(*args):
            result = category_record(*args)
            if args[3] == "swift_stub":
                result["class"]["swift_type"] = {"contexts": contexts}
            return result

        def signature(cache, address):
            if failure and address == 0x1200:
                raise ValueError("malformed signature")
            return {"descriptor_address": hex(address)}

        with tempfile.TemporaryDirectory() as directory:
            image = FakeImage()
            image.sections[("__DATA_CONST", "__objc_classlist")] = (0x500, 8)
            output = io.StringIO()
            with CacheSet(str(category_fixture(directory))) as cache:
                with patch("unified.inventory", return_value={"classes": [mock_class()]}), \
                     patch("unified.header_images", return_value=[{}] * 5), \
                     patch("unified.category_record", side_effect=category), \
                     patch("unified.generic_signature", side_effect=signature) as decode:
                    errors = emit_inventory(image, cache, output, class_filter,
                                            {0x2d00: {"_OBJC_CLASS_$_StubName"}})
                    calls = [call.args[1] for call in decode.call_args_list]
        return errors, [json.loads(line) for line in output.getvalue().splitlines()], calls

    def test_generic_signatures_for_multiple_ancestors(self):
        errors, records, calls = self.run_generic_fixture()
        self.assertEqual(errors, 0)
        self.assertEqual(calls, [0x1100, 0x1200])
        stub = next(row["metadata"]["class"] for row in records
                    if row["kind"] == "category" and
                    row["metadata"]["class"]["kind"] == "swift_stub")
        contexts = stub["swift_type"]["contexts"]
        self.assertEqual(contexts[1]["generic_signature"]["descriptor_address"], "0x1100")
        self.assertEqual(contexts[2]["generic_signature"]["descriptor_address"], "0x1200")
        self.assertNotIn("generic_signature", contexts[0])
        self.assertNotIn("generic_signature", contexts[3])

    def test_malformed_generic_signature_is_inline(self):
        errors, records, calls = self.run_generic_fixture(failure=True)
        self.assertEqual(calls, [0x1100, 0x1200])
        self.assertEqual(errors, 1)
        self.assertEqual(records[-1]["errors"], 1)
        stub = next(row["metadata"]["class"] for row in records
                    if row["kind"] == "category" and
                    row["metadata"]["class"]["kind"] == "swift_stub")
        self.assertEqual(stub["swift_type"]["contexts"][2]["generic_signature"],
                         {"error": "malformed signature", "context": "swift_generic.0x1200"})

    def test_filtered_stub_does_not_decode_signatures(self):
        errors, records, calls = self.run_generic_fixture(class_filter="OtherClass", failure=True)
        self.assertEqual(errors, 0)
        self.assertEqual(calls, [])
        self.assertFalse(any(row["kind"] == "category" and
                             row["metadata"]["class"]["kind"] == "swift_stub"
                             for row in records))

    def run_fixture(self, method="0x2a00", resolve_stub=True, superclass=None):
        with tempfile.TemporaryDirectory() as directory:
            image = FakeImage()
            image.sections[("__DATA_CONST", "__objc_classlist")] = (0x500, 8)
            image.sections[("__DATA_CONST", "__objc_protolist")] = (0x600, 8)
            fake_images = [{"index": i, "header_address": hex(i),
                            "image_info_address": None, "paths": [f"/image-{i}"]}
                           for i in range(5)]
            output = io.StringIO()
            with CacheSet(str(category_fixture(directory))) as cache:
                cls = mock_class(method)
                cls.update({"superclass_address": superclass, "superclass": None})
                with patch("unified.inventory", return_value={"classes": [cls]}), \
                     patch("unified.header_images", return_value=fake_images), \
                     patch("unified.protocol_section", return_value=[0x2500]):
                    symbols = {0x2d00: {"_OBJC_CLASS_$_StubName"}} if resolve_stub else {}
                    errors = emit_inventory(image, cache, output, symbols=symbols)
            return errors, [json.loads(line) for line in output.getvalue().splitlines()]

    def test_stream_integrates_all_record_types(self):
        errors, records = self.run_fixture()
        self.assertEqual(errors, 0)
        summary = records[-1]
        self.assertEqual(summary, {"kind": "summary", "classes": 1, "categories": 2,
                                   "protocols": 2, "errors": 0, "unresolved_stub_names": 0,
                                   "standalone_stubs": 0, "unresolved_standalone_stub_names": 0,
                                   "standalone_stub_contexts": {
                                       "nominal": 0, "non_nominal": 0,
                                       "unresolved": 0, "unrecognized": 0}})
        cls = next(row for row in records if row["kind"] == "class")
        self.assertEqual(records[0]["schema"], 9)
        self.assertEqual(cls["details"]["instance"]["methods"]["lists"][0]
                         ["methods"][0]["selector"], "hello")
        method = cls["details"]["instance"]["methods"]["lists"][0]["methods"][0]
        self.assertEqual(method["decoded_types"]["status"], "ok")
        prop = cls["details"]["instance"]["properties"][0]["properties"][0]
        self.assertEqual(prop["decoded_attributes"]["type_encoding"], "@")
        self.assertEqual(cls["details"]["instance"]["properties"][0]["image"]["paths"],
                         ["/image-3"])
        self.assertEqual(cls["details"]["instance"]["protocols"][0]["protocols"][0]["name"],
                         "Alpha")
        cat = next(row["metadata"] for row in records if row["kind"] == "category")
        self.assertEqual(cat["class"]["name"], "OtherClass")
        self.assertEqual(cat["protocols"][0]["image"]["paths"], ["/image-4"])
        self.assertEqual({row["metadata"]["name"] for row in records
                          if row["kind"] == "protocol"}, {"Alpha", "Beta"})

    def test_error_is_visible_and_summary_is_incomplete(self):
        errors, records = self.run_fixture("0x9000")
        self.assertEqual(errors, 1)
        cls = next(row for row in records if row["kind"] == "class")
        self.assertIn("unmapped", cls["details"]["instance"]["methods"]["error"])
        self.assertEqual(records[-1]["errors"], 1)

    def test_unresolved_stub_is_reported_not_counted_as_decode_error(self):
        errors, records = self.run_fixture(resolve_stub=False)
        self.assertEqual(errors, 0)
        self.assertEqual(records[-1]["unresolved_stub_names"], 1)
        stub = next(row["metadata"]["class"] for row in records
                    if row["kind"] == "category" and
                    row["metadata"]["class"]["kind"] == "swift_stub")
        self.assertIsNone(stub["name"])
        self.assertEqual(stub["name_resolution"], "no_matching_objc_class_symbol")

    def test_cross_subcache_superclass_and_unmapped(self):
        errors, rows = self.run_fixture(superclass="0x2b00")
        cls = next(row["metadata"] for row in rows if row["kind"] == "class")
        self.assertEqual(errors, 0)
        self.assertEqual(cls["superclass"], "OtherClass")
        self.assertEqual(cls["superclass_resolution"], "cache_class_metadata")
        errors, rows = self.run_fixture(superclass="0x9000")
        cls = next(row["metadata"] for row in rows if row["kind"] == "class")
        self.assertEqual(errors, 1)
        self.assertEqual(cls["superclass_resolution"], "unresolved")
        self.assertIn("unmapped", cls["superclass_error"])

    def test_standalone_stub_preserves_non_nominal_context(self):
        class StubImage(FakeImage):
            def __init__(self):
                super().__init__()
                self.sections[("__DATA", "__objc_stublist")] = (0x700, 16)
            def unpack(self, fmt, address):
                if address in (0x700, 0x708):
                    return (0x2d00,)
                return super().unpack(fmt, address)
        detail = {"descriptor_address": "0x1234", "context_status": "non_nominal",
                  "context_chain": {"qualified_name": None, "contexts": [
                      {"kind": "module", "name": "Module"},
                      {"kind": "anonymous", "name": None}]}}
        with tempfile.TemporaryDirectory() as directory:
            output = io.StringIO()
            with CacheSet(str(category_fixture(directory))) as cache:
                with patch("unified.header_images", return_value=[{}] * 5), \
                     patch("unified.descriptor_details", return_value=detail):
                    errors = emit_inventory(StubImage(), cache, output, symbols={})
        records = [json.loads(line) for line in output.getvalue().splitlines()]
        stub = next(row["metadata"] for row in records if row["kind"] == "stub")
        self.assertEqual(errors, 0)
        self.assertIsNone(stub["name"])
        self.assertEqual(stub["descriptor_details"], detail)
        self.assertEqual(len(stub["slots"]), 2)
        self.assertEqual(records[-1]["standalone_stubs"], 1)
        self.assertEqual(records[-1]["unresolved_standalone_stub_names"], 1)
        self.assertEqual(records[-1]["standalone_stub_contexts"]["non_nominal"], 1)

    def test_invalid_stub_sections(self):
        from stub_list import stub_sections
        image = FakeImage()
        image.sections[("__DATA", "__objc_stublist")] = (0x700, 7)
        with self.assertRaisesRegex(ValueError, "size"):
            stub_sections(image)
        image.sections[("__DATA", "__objc_stublist")] = (0x700, 8)
        with patch.object(image, "unpack", return_value=(0,)):
            with self.assertRaisesRegex(ValueError, "null stub"):
                stub_sections(image)

    def test_standalone_context_summary_states(self):
        output = io.StringIO()
        addresses = {address: [] for address in range(1, 5)}
        statuses = iter(("nominal", "non_nominal", "unresolved", None))
        def stub(*args):
            return {"address": hex(args[1]), "name": None,
                    "initializer_address": hex(args[1] + 100)}
        def details(*args):
            status = next(statuses)
            return {"context_status": status} if status else None
        with tempfile.TemporaryDirectory() as directory:
            with CacheSet(str(category_fixture(directory))) as cache:
                with patch("unified.header_images", return_value=[]), \
                     patch("unified.section_categories", return_value={}), \
                     patch("unified.stub_sections", return_value=addresses), \
                     patch("unified.class_reference", side_effect=stub), \
                     patch("unified.descriptor_details", side_effect=details):
                    errors = emit_inventory(FakeImage(), cache, output, symbols={})
        summary = json.loads(output.getvalue().splitlines()[-1])
        self.assertEqual(errors, 0)
        self.assertEqual(summary["standalone_stub_contexts"], {
            "nominal": 1, "non_nominal": 1, "unresolved": 1, "unrecognized": 1})
        self.assertEqual(summary["unresolved_standalone_stub_names"], 4)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_GROUP_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_GROUP_IMAGE for Tahoe")
    def test_tahoe_groupactivities_standalone_stubs(self):
        from stub_list import stub_sections
        from categories import class_reference
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_GROUP_IMAGE"]).read_bytes())
        stubs = stub_sections(image)
        self.assertEqual(set(stubs), {0x7ffb42fd5038, 0x7ffb42fd5a48})
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            names = {class_reference(cache, address, "swift_stub", {})["swift_type"]
                     ["qualified_name"] for address in stubs}
        self.assertEqual(names, {"GroupActivities.SystemCoordinatorHostConnection",
                                 "GroupActivities.SystemCoordinatorClientConnection"})

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_MAIL_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_MAIL_IMAGE for Tahoe")
    def test_tahoe_mailui_anonymous_stub(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_MAIL_IMAGE"]).read_bytes())
        output = io.StringIO()
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            errors = emit_inventory(image, cache, output)
        records = [json.loads(line) for line in output.getvalue().splitlines()]
        self.assertEqual(errors, 0)
        stub = next(row["metadata"] for row in records if row["kind"] == "stub")
        self.assertEqual(stub["address"], "0x7ffa4340d418")
        self.assertIsNone(stub["name"])
        self.assertEqual(stub["initializer_address"], "0x7ffa0c43d1f0")
        details = stub["descriptor_details"]
        self.assertEqual(details["context_status"], "non_nominal")
        self.assertEqual([part["kind"] for part in details["context_chain"]["contexts"]],
                         ["module", "anonymous", "class"])
        self.assertTrue(details["context_chain"]["contexts"][1]["has_mangled_name"])
        self.assertEqual(records[-1]["standalone_stubs"], 1)
        self.assertEqual(records[-1]["unresolved_standalone_stub_names"], 1)
        self.assertEqual(records[-1]["standalone_stub_contexts"]["non_nominal"], 1)

    @unittest.skipUnless(os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_IMAGE"),
                         "set OBJC_TEST_CACHE and OBJC_TEST_IMAGE for Tahoe integration")
    def test_tahoe_full_inventory(self):
        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        with tempfile.TemporaryFile(mode="w+t") as output:
            with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
                errors = emit_inventory(image, cache, output)
            output.seek(0)
            rows = (json.loads(line) for line in output)
            kinds = {}
            summary = None
            app = None
            resolutions = {}
            for row in rows:
                kinds[row["kind"]] = kinds.get(row["kind"], 0) + 1
                if row["kind"] == "class":
                    resolution = row["metadata"]["superclass_resolution"]
                    resolutions[resolution] = resolutions.get(resolution, 0) + 1
                if row["kind"] == "class" and row["metadata"]["name"] == "NSApplication":
                    app = row
                if row["kind"] == "summary":
                    summary = row
        self.assertEqual(errors, 0)
        self.assertEqual(summary, {"kind": "summary", "classes": 2573, "categories": 68,
                                   "protocols": 1031, "errors": 0, "unresolved_stub_names": 0,
                                   "standalone_stubs": 0, "unresolved_standalone_stub_names": 0,
                                   "standalone_stub_contexts": {
                                       "nominal": 0, "non_nominal": 0,
                                       "unresolved": 0, "unrecognized": 0}})
        self.assertEqual(kinds["image"], 3144)
        self.assertEqual(resolutions, {"cache_class_metadata": 1202,
                                       "image_class_list": 1371})
        self.assertEqual(sum(item["count"] for item in app["details"]["instance"]
                             ["methods"]["lists"]), 915)


if __name__ == "__main__":
    unittest.main()
