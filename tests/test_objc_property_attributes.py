#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Synthetic and real-AppKit checks for property attribute decoding."""

import json
import os
import pathlib
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from property_attributes import (  # noqa: E402
    STATUS_DUPLICATE,
    STATUS_EMPTY,
    STATUS_MALFORMED,
    STATUS_OK,
    STATUS_TRUNCATED,
    decode_property_attributes,
    parse_property_attributes,
)

# Attribute samples mirrored from real AppKit metadata and Clang's encoding
# rules.  Keep these synthetic so the unit tests do not need the cache.
REAL_SAMPLES = [
    'T@"NSArray",N,R',
    'T@"NSMenuItem",N,&,VmenuItem',
    'T@"NSButtonCell",N,W,VbuttonCell',
    'T@"<NSSliderTickMarksDelegate>",N,W,VtickMarkDelegate',
    'T@?,C,N,G_navigationCompletion,S_setNavigationCompletion:,'
    'V_navigationCompletion',
    'Tq,N,G_badgeValue,S_setBadgeValue:,V_badgeValue',
    'T{CGRect={CGPoint=dd}{CGSize=dd}},N,V_frame',
    'T^{_CGLContextObject=^{__GLIContextRec}'
    '{__GLIFunctionDispatchRec=^?^?}},R',
    'T{NSDPPropertyInfo=[3:]^{__CFString}SS},R,V_propertyInfo',
    'T{__SPFlags=b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1},R',
    'Tc,D,GisAccessibilityElement',
    'TI,R,N,V_exitReplacementWindowID',
    'Tr^{CGPath=},N,&',
    'Tq,?,R,N',
    'T^v,N,V_identifier',
]


class PropertyAttributeTests(unittest.TestCase):
    def assertClean(self, raw, **expected):
        result = parse_property_attributes(raw)
        self.assertEqual(result["raw"], raw)
        self.assertEqual(result["status"], STATUS_OK, result["issues"])
        self.assertTrue(result["valid"])
        self.assertEqual(result["issues"], [])
        for key, value in expected.items():
            self.assertEqual(result[key], value, key)
        return result

    def test_flags_and_value_attributes(self):
        result = self.assertClean(
            'T@"NSString",C,N,Gtitle,SsetTitle:,V_title',
            type_encoding='@"NSString"',
            copy=True,
            nonatomic=True,
            readonly=False,
            retain=False,
            weak=False,
            dynamic=False,
            getter="title",
            setter="setTitle:",
            ivar="_title",
        )
        self.assertEqual(result["duplicates"], [])
        self.assertEqual(result["unknown"], [])
        self.assertEqual([item["name"] for item in result["attributes"]],
                         ["T", "C", "N", "G", "S", "V"])
        self.assertEqual([item["value"] for item in result["attributes"]],
                         ['@"NSString"', "", "", "title", "setTitle:", "_title"])

        self.assertClean("T@,&,N,Vobject", type_encoding="@", retain=True,
                         nonatomic=True, ivar="object")
        self.assertClean("T@,W,N,Vdelegate", weak=True, nonatomic=True,
                         ivar="delegate")
        self.assertClean("Tc,D", dynamic=True, type_encoding="c")
        self.assertClean("T@,P", gc_collectable=True)
        self.assertClean("Tq,?,R,N", optional=True, readonly=True,
                         nonatomic=True, type_encoding="q", getter=None)
        self.assertClean("T#", type_encoding="#")
        self.assertClean("T:", type_encoding=":")
        self.assertClean("T^v", type_encoding="^v")
        self.assertClean("T@?", type_encoding="@?")

    def test_nested_and_quoted_type_encodings_do_not_split_attributes(self):
        samples = {
            'T@"NSArray<NSString *>",N,C,V_items': (
                '@"NSArray<NSString *>"', {"nonatomic": True, "copy": True}),
            'T"{CGPoint=dd}",N,V_point': (
                '"{CGPoint=dd}"', {"nonatomic": True}),
            'T^{CGRect={CGPoint=dd}{CGSize=dd}},R': (
                '^{CGRect={CGPoint=dd}{CGSize=dd}}', {"readonly": True}),
            'T@"<ProtoA,ProtoB>",W,N': (
                '@"<ProtoA,ProtoB>"', {"weak": True, "nonatomic": True}),
            'T@"Foo,Bar",N,R': (
                '@"Foo,Bar"', {"nonatomic": True, "readonly": True}),
            'T@<ProtoA,ProtoB>,N': (
                "@<ProtoA,ProtoB>", {"nonatomic": True}),
            'T[3:],N': ("[3:]", {"nonatomic": True}),
            'T(unionName=id),?': ("(unionName=id)", {"optional": True}),
            r'T@"Escaped\"Name,StillType",R': (
                r'@"Escaped\"Name,StillType"', {"readonly": True}),
            'T{Outer={Inner=ii}[2i]},V_slots': (
                '{Outer={Inner=ii}[2i]}', {"ivar": "_slots"}),
        }
        for raw, (encoding, flags) in samples.items():
            with self.subTest(raw=raw):
                result = self.assertClean(raw, type_encoding=encoding)
                for key, value in flags.items():
                    self.assertEqual(result[key], value, key)
                self.assertGreaterEqual(len(result["attributes"]), 1 + len(flags))

        # The comma in a nested encoding must not leak into the next token.
        result = self.assertClean(
            'T^{_CGLContextObject=^{__GLIContextRec}'
            '{__GLIFunctionDispatchRec=^?^?}},R')
        self.assertIsNone(result["getter"])
        self.assertIsNone(result["setter"])
        self.assertIsNone(result["ivar"])

        # Verify all representative real format strings decode cleanly.
        for raw in REAL_SAMPLES:
            with self.subTest(real=raw):
                result = parse_property_attributes(raw)
                self.assertEqual(result["status"], STATUS_OK, result["issues"])
                self.assertIsNotNone(result["type_encoding"])
                self.assertTrue(result["type_encoding"])

    def test_unknown_attributes_are_preserved_explicitly(self):
        result = self.assertClean(
            'T@,Zvalue,Q,"LongName"=tail',
            type_encoding="@",
        )
        self.assertEqual(result["unknown"], [
            {"raw": "Zvalue", "name": "Z", "value": "value"},
            {"raw": "Q", "name": "Q", "value": ""},
            {"raw": '"LongName"=tail', "name": "LongName",
             "value": "=tail"},
        ])
        self.assertEqual([item["raw"] for item in result["attributes"]],
                         ["T@", "Zvalue", "Q", '"LongName"=tail'])
        # Unknown attributes do not become recognized flags or values.
        self.assertFalse(result["readonly"])
        self.assertFalse(result["nonatomic"])
        self.assertFalse(result["copy"])
        self.assertEqual(result["ivar"], None)

    def test_empty_inputs_are_explicit(self):
        for raw in (None, ""):
            with self.subTest(raw=raw):
                result = parse_property_attributes(raw)
                self.assertEqual(result["raw"], raw)
                self.assertEqual(result["status"], STATUS_EMPTY)
                self.assertFalse(result["valid"])
                self.assertEqual(result["attributes"], [])
                self.assertEqual(result["issues"][0]["kind"], STATUS_EMPTY)
                self.assertIsNone(result["type_encoding"])
                self.assertFalse(result["readonly"])
                self.assertFalse(result["nonatomic"])

        with self.assertRaises(TypeError):
            parse_property_attributes(b"T@")

    def test_truncated_inputs_are_explicit_and_not_misassigned(self):
        cases = {
            'T@"NSString,N,R': ("unterminated_quote", {"nonatomic": False,
                                                       "readonly": False}),
            "T@{CGPoint=dd,N,R": ("unclosed_delimiter",
                                  {"nonatomic": False, "readonly": False}),
            "T@,G": ("missing_attribute_value", {"getter": None}),
            "T@,S": ("missing_attribute_value", {"setter": None}),
            "T@,V": ("missing_attribute_value", {"ivar": None}),
            "T": ("missing_attribute_value", {"type_encoding": None}),
            'T@"unterminated\\': ("unterminated_quote", {}),
        }
        for raw, (code, absent) in cases.items():
            with self.subTest(raw=raw):
                result = parse_property_attributes(raw)
                self.assertEqual(result["status"], STATUS_TRUNCATED,
                                 result["issues"])
                self.assertFalse(result["valid"])
                codes = {item["code"] for item in result["issues"]}
                self.assertIn(code, codes)
                for key, value in absent.items():
                    self.assertEqual(result[key], value, key)
                # The raw input and every token are retained for inspection.
                self.assertEqual(result["raw"], raw)

        # A missing value on an otherwise valid property does not discard the
        # other parsed attributes, but the overall status stays truncated.
        result = parse_property_attributes("T@,N,R,G")
        self.assertEqual(result["status"], STATUS_TRUNCATED)
        self.assertTrue(result["nonatomic"])
        self.assertTrue(result["readonly"])
        self.assertIsNone(result["getter"])

    def test_malformed_inputs_are_explicit_and_not_misassigned(self):
        cases = [
            ("T@,Gtitle,", "empty_attribute"),
            (",T@", "empty_attribute"),
            ("T@,,N", "empty_attribute"),
            ("T@, ,N", "blank_attribute"),
            ("T@, N", "surrounding_whitespace"),
            ("T@,Readonly", "unexpected_attribute_value"),
            ("T@,Nonatomic", "unexpected_attribute_value"),
            ("N,R", "missing_type_attribute"),
            ("N,T@", "type_not_first"),
            ("T{CGPoint=dd],N", "mismatched_delimiter"),
            ("T@},N", "unexpected_closing_delimiter"),
            ('T@,""', "empty_attribute_name"),
        ]
        for raw, code in cases:
            with self.subTest(raw=raw):
                result = parse_property_attributes(raw)
                self.assertIn(result["status"],
                              (STATUS_MALFORMED, STATUS_TRUNCATED),
                              result["issues"])
                self.assertNotEqual(result["status"], STATUS_OK)
                self.assertFalse(result["valid"])
                codes = {item["code"] for item in result["issues"]}
                self.assertIn(code, codes)

        # A flag-looking unknown/typo must not set the flag.
        for raw in ("T@,Readonly", "T@,Nonatomic", "T@,Copy", "T@,Weak"):
            result = parse_property_attributes(raw)
            self.assertEqual(result["status"], STATUS_MALFORMED)
            self.assertFalse(result["readonly"])
            self.assertFalse(result["nonatomic"])
            self.assertFalse(result["copy"])
            self.assertFalse(result["weak"])
            self.assertEqual(len(result["unknown"]), 0)

        # Trailing value on a value attribute is preserved rather than split.
        result = parse_property_attributes("T@,Gtitle,")
        self.assertEqual(result["status"], STATUS_MALFORMED)
        self.assertEqual(result["getter"], "title")
        self.assertEqual([issue["code"] for issue in result["issues"]],
                         ["empty_attribute"])

    def test_duplicate_attributes_are_explicit_and_keep_first_value(self):
        result = parse_property_attributes("T@,N,R,R")
        self.assertEqual(result["status"], STATUS_DUPLICATE)
        self.assertFalse(result["valid"])
        self.assertTrue(result["nonatomic"])
        self.assertTrue(result["readonly"])
        self.assertEqual(result["duplicates"], [
            {"name": "R", "values": ["", ""], "raw": ["R", "R"]},
        ])
        self.assertIn("duplicate_attribute",
                      {item["code"] for item in result["issues"]})

        result = parse_property_attributes("T@,Gfirst,Gsecond,V_one")
        self.assertEqual(result["status"], STATUS_DUPLICATE)
        self.assertEqual(result["getter"], "first")
        self.assertEqual(result["ivar"], "_one")
        self.assertEqual(result["duplicates"], [{
            "name": "G",
            "values": ["first", "second"],
            "raw": ["Gfirst", "Gsecond"],
        }])
        self.assertEqual([item["raw"] for item in result["attributes"]],
                         ["T@", "Gfirst", "Gsecond", "V_one"])

        result = parse_property_attributes("T@,Tq,N")
        self.assertEqual(result["status"], STATUS_DUPLICATE)
        self.assertEqual(result["type_encoding"], "@")
        self.assertEqual(result["duplicates"][0]["name"], "T")
        self.assertEqual(result["duplicates"][0]["values"], ["@", "q"])

        result = parse_property_attributes("T@,SsetA:,SsetB:,W,W")
        self.assertEqual(result["status"], STATUS_DUPLICATE)
        self.assertEqual(result["setter"], "setA:")
        self.assertTrue(result["weak"])
        self.assertEqual({item["name"] for item in result["duplicates"]},
                         {"S", "W"})

        # Duplicate plus malformed reports both explicitly; malformed wins the
        # single primary status while issues retains every problem.
        result = parse_property_attributes("T@,R,R,")
        self.assertEqual(result["status"], STATUS_MALFORMED)
        codes = {item["code"] for item in result["issues"]}
        self.assertEqual(codes, {"duplicate_attribute", "empty_attribute"})
        self.assertEqual(result["duplicates"][0]["name"], "R")

        # Duplicate unknown names are also surfaced, never silently collapsed.
        result = parse_property_attributes("T@,Zfoo,Zbar")
        self.assertEqual(result["status"], STATUS_DUPLICATE)
        self.assertEqual(len(result["unknown"]), 2)
        self.assertEqual(result["unknown"][1]["value"], "bar")

    def test_decode_alias_and_single_token_type_validation(self):
        self.assertIs(decode_property_attributes, parse_property_attributes)
        result = parse_property_attributes('T@"NSObject<P>",N,C')
        self.assertEqual(result["type_encoding"], '@"NSObject<P>"')
        self.assertEqual(result["attributes"][0]["raw"], 'T@"NSObject<P>"')
        self.assertEqual(result["attributes"][0]["kind"], "type")

    def test_real_appkit_properties_optional_cache_validation(self):
        """Validate real AppKit properties without concurrent cache opens."""
        attributes = []
        source = None
        unified_path = ROOT / "temp" / "appkit-unified.jsonl"
        cache_path = os.environ.get("OBJC_TEST_CACHE")
        image_path = os.environ.get("OBJC_TEST_IMAGE")

        if unified_path.is_file():
            source = "unified"
            with unified_path.open(encoding="utf-8") as handle:
                for line in handle:
                    if not line.strip():
                        continue
                    record = json.loads(line)
                    if record.get("kind") not in ("class", "protocol"):
                        continue
                    _collect_attributes(record, attributes)
        elif cache_path and image_path:
            source = "cache"
            # Open the shared cache exactly once for this validation.
            from cache import CacheSet
            from inventory import inventory
            from macho import MachO
            from metadata import protocol_graph, protocols, properties

            image = MachO(pathlib.Path(image_path).read_bytes())
            app = next(item for item in inventory(image)["classes"]
                       if item["name"] == "NSApplication")
            with CacheSet(cache_path) as cache:
                properties_addresses = [
                    int(app["properties_address"], 16)
                    if app["properties_address"] else 0,
                    int(app["metaclass"]["properties_address"], 16)
                    if app["metaclass"]["properties_address"] else 0,
                ]
                for address in properties_addresses:
                    for group in properties(cache, address):
                        for item in group["properties"]:
                            attributes.append(item["attributes"])
                roots = []
                for item in (app, app["metaclass"]):
                    address = int(item["protocols_address"], 16) \
                        if item["protocols_address"] else 0
                    for group in protocols(cache, address):
                        roots.extend(int(entry["address"], 16)
                                     for entry in group["protocols"])
                for protocol in protocol_graph(cache, roots):
                    for key in ("instance_properties", "class_properties"):
                        for group in protocol[key]:
                            for item in group["properties"]:
                                attributes.append(item["attributes"])
        else:
            self.skipTest("no temp/appkit-unified.jsonl or OBJC_TEST_CACHE/"
                          "OBJC_TEST_IMAGE for AppKit property validation")
        attributes = [item for item in attributes if item]
        self.assertGreater(len(attributes), 100,
                           f"too few properties from {source}")
        saw_quoted = saw_nested = saw_weak = saw_getter = saw_optional = False
        for raw in attributes:
            result = parse_property_attributes(raw)
            self.assertEqual(result["status"], STATUS_OK,
                             f"{raw!r}: {result['issues']}")
            self.assertTrue(result["valid"], raw)
            self.assertIsNotNone(result["type_encoding"], raw)
            self.assertTrue(result["type_encoding"], raw)
            self.assertEqual(result["raw"], raw)
            joined = ",".join(item["raw"] for item in result["attributes"])
            self.assertEqual(joined, raw)
            saw_quoted |= result["type_encoding"].startswith('@"')
            saw_nested |= any(char in result["type_encoding"]
                              for char in "[{(")
            saw_weak |= result["weak"]
            saw_getter |= result["getter"] is not None
            saw_optional |= result["optional"]
        self.assertTrue(saw_quoted)
        self.assertTrue(saw_nested)
        self.assertTrue(saw_weak)
        self.assertTrue(saw_getter)
        self.assertTrue(saw_optional)


def _collect_attributes(node, output):
    """Recursively collect every property identifier from unified JSON."""
    if isinstance(node, dict):
        attributes = node.get("attributes")
        if isinstance(attributes, str):
            output.append(attributes)
        for value in node.values():
            _collect_attributes(value, output)
    elif isinstance(node, list):
        for value in node:
            _collect_attributes(value, output)


if __name__ == "__main__":
    unittest.main()
