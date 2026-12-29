#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Synthetic tests for Objective-C type and method encoding parsing."""

import json
import os
import pathlib
import shutil
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/objc-list"))
from type_encoding import (  # noqa: E402
    PRIMITIVE_TYPES,
    QUALIFIERS,
    STATUS_INVALID,
    STATUS_OK,
    STATUS_TRUNCATED,
    STATUS_UNKNOWN,
    parse_method_type_encoding,
    parse_type_encoding,
)


def codes(result):
    return [issue.code for issue in result.issues]


class TypeEncodingTests(unittest.TestCase):
    def test_all_primitive_types(self):
        expected = {
            "c": "char", "i": "int", "s": "short", "q": "long long",
            "C": "unsigned char", "I": "unsigned int",
            "S": "unsigned short", "Q": "unsigned long long",
            "f": "float", "d": "double", "D": "long double",
            "B": "bool", "v": "void", "*": "char *",
            "t": "__int128", "T": "unsigned __int128",
        }
        for symbol, name in PRIMITIVE_TYPES.items():
            result = parse_type_encoding(symbol)
            self.assertEqual(result.status, STATUS_OK, symbol)
            self.assertEqual(result.raw, symbol)
            self.assertEqual(result.remainder, "")
            node = result.type
            self.assertEqual(node.kind, "primitive")
            self.assertEqual(node.symbol, symbol)
            self.assertEqual(node.name, name)
            self.assertEqual((node.start, node.end), (0, 1))
            self.assertTrue(node.complete)
        for symbol, name in expected.items():
            self.assertEqual(PRIMITIVE_TYPES[symbol], name)

    def test_special_types(self):
        for raw, kind, name in (("#", "class", "Class"),
                                (":", "selector", "SEL")):
            result = parse_type_encoding(raw)
            self.assertEqual(result.status, STATUS_OK)
            self.assertEqual(result.type.kind, kind)
            self.assertEqual(result.type.symbol, raw)
            self.assertEqual(result.type.name, name)
        function = parse_type_encoding("?")
        self.assertEqual(function.status, STATUS_OK)
        self.assertEqual(function.type.kind, "function")
        pointer = parse_type_encoding("^?")
        self.assertEqual(pointer.status, STATUS_OK)
        self.assertEqual(pointer.type.kind, "pointer")
        self.assertEqual(pointer.type.inner.kind, "function")
        self.assertEqual(pointer.raw, "^?")

    def test_qualifiers_and_pointer_nesting(self):
        self.assertEqual(QUALIFIERS, {
            "r": "const", "n": "in", "N": "inout", "o": "out",
            "O": "bycopy", "R": "byref", "V": "oneway", "A": "atomic",
        })
        result = parse_type_encoding("rn^i")
        self.assertEqual(result.status, STATUS_OK)
        node = result.type
        self.assertEqual(node.kind, "qualified")
        self.assertEqual(node.qualifiers, ("r", "n"))
        self.assertEqual(node.raw, "rn^i")
        self.assertEqual(node.inner.kind, "pointer")
        self.assertEqual(node.inner.inner.kind, "primitive")
        self.assertEqual(node.inner.inner.symbol, "i")

        atomic = parse_type_encoding("Aq")
        self.assertEqual(atomic.status, STATUS_OK)
        self.assertEqual(atomic.type.qualifiers, ("A",))
        self.assertEqual(atomic.type.inner.symbol, "q")

        oneway = parse_type_encoding("VO@")
        self.assertEqual(oneway.status, STATUS_OK)
        self.assertEqual(oneway.type.qualifiers, ("V", "O"))
        self.assertEqual(oneway.type.inner.kind, "object")

        nested = parse_type_encoding("^^i")
        self.assertEqual(nested.status, STATUS_OK)
        self.assertEqual(nested.type.inner.kind, "pointer")
        self.assertEqual(nested.type.inner.inner.symbol, "i")

        truncated = parse_type_encoding("^")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertEqual(truncated.type.kind, "pointer")
        self.assertIsNone(truncated.type.inner)
        self.assertFalse(truncated.type.complete)
        self.assertEqual(codes(truncated), ["missing_pointee"])

        missing = parse_type_encoding("r")
        self.assertEqual(missing.status, STATUS_TRUNCATED)
        self.assertEqual(missing.type.kind, "qualified")
        self.assertEqual(missing.type.qualifiers, ("r",))
        self.assertIsNone(missing.type.inner)

    def test_complex_types(self):
        for raw, inner_symbol in (("jf", "f"), ("jd", "d")):
            result = parse_type_encoding(raw)
            self.assertEqual(result.status, STATUS_OK)
            self.assertEqual(result.type.kind, "complex")
            self.assertEqual(result.type.inner.symbol, inner_symbol)
            self.assertEqual(result.raw, raw)
        truncated = parse_type_encoding("j")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertEqual(codes(truncated), ["missing_complex_base"])

    def test_objects_and_protocols(self):
        plain = parse_type_encoding("@")
        self.assertEqual(plain.status, STATUS_OK)
        self.assertEqual(plain.type.kind, "object")
        self.assertIsNone(plain.type.class_name)
        self.assertEqual(plain.type.protocols, ())

        named = parse_type_encoding('@"NSString"')
        self.assertEqual(named.status, STATUS_OK)
        self.assertEqual(named.type.class_name, "NSString")
        self.assertEqual(named.type.protocols, ())
        self.assertEqual(named.type.quoted_content, "NSString")
        self.assertEqual(named.raw, '@"NSString"')

        proto_id = parse_type_encoding('@"<NSCopying>"')
        self.assertEqual(proto_id.status, STATUS_OK)
        self.assertIsNone(proto_id.type.class_name)
        self.assertEqual(proto_id.type.protocols, ("NSCopying",))

        qualified = parse_type_encoding(
            '@"NSTableView<NSTableViewDelegate><NSUserInterfaceItemIdentification>"')
        self.assertEqual(qualified.status, STATUS_OK)
        self.assertEqual(qualified.type.class_name, "NSTableView")
        self.assertEqual(qualified.type.protocols, (
            "NSTableViewDelegate", "NSUserInterfaceItemIdentification"))
        self.assertEqual(
            qualified.type.quoted_content,
            "NSTableView<NSTableViewDelegate><NSUserInterfaceItemIdentification>")

        swift = parse_type_encoding('@"MyModule.MyClass"')
        self.assertEqual(swift.status, STATUS_OK)
        self.assertEqual(swift.type.class_name, "MyModule.MyClass")

        malformed = parse_type_encoding('@"Foo<P>Bar"')
        self.assertEqual(malformed.status, STATUS_INVALID)
        self.assertEqual(malformed.type.class_name, "Foo")
        self.assertEqual(malformed.type.protocols, ("P",))
        self.assertEqual(malformed.type.quoted_content, "Foo<P>Bar")
        self.assertEqual(malformed.raw, '@"Foo<P>Bar"')
        self.assertEqual(codes(malformed), ["malformed_object_qualifiers"])

        empty_protocol = parse_type_encoding('@"Foo<>"')
        self.assertEqual(empty_protocol.status, STATUS_INVALID)
        self.assertEqual(empty_protocol.type.protocols, ())
        self.assertEqual(codes(empty_protocol),
                         ["malformed_object_qualifiers"])

        empty = parse_type_encoding('@""')
        self.assertEqual(empty.status, STATUS_INVALID)
        self.assertEqual(empty.type.quoted_content, "")
        self.assertIsNone(empty.type.class_name)

        unterminated = parse_type_encoding('@"Foo')
        self.assertEqual(unterminated.status, STATUS_TRUNCATED)
        self.assertEqual(unterminated.type.kind, "object")
        self.assertFalse(unterminated.type.complete)
        self.assertEqual(unterminated.type.quoted_content, "Foo")
        self.assertIsNone(unterminated.type.class_name)
        self.assertEqual(codes(unterminated), ["unterminated_object_name"])

        unquoted_protocol = parse_type_encoding("@<P>")
        self.assertEqual(unquoted_protocol.status, STATUS_INVALID)
        self.assertEqual(unquoted_protocol.type.kind, "object")
        self.assertEqual(unquoted_protocol.remainder, "<P>")
        self.assertEqual(codes(unquoted_protocol), ["trailing_data"])

    def test_blocks_and_extended_signatures(self):
        bare = parse_type_encoding("@?")
        self.assertEqual(bare.status, STATUS_OK)
        self.assertEqual(bare.type.kind, "block")
        self.assertIsNone(bare.type.signature)

        empty_args = parse_type_encoding("@?<v@?>")
        self.assertEqual(empty_args.status, STATUS_OK)
        signature = empty_args.type.signature
        self.assertIsNotNone(signature)
        self.assertEqual(signature.return_type.symbol, "v")
        self.assertEqual(signature.self_type.kind, "block")
        self.assertEqual(signature.self_type.raw, "@?")
        self.assertEqual(signature.parameters, ())
        self.assertTrue(signature.complete)
        self.assertEqual(signature.raw, "<v@?>")
        self.assertEqual(empty_args.raw, "@?<v@?>")

        with_args = parse_type_encoding("@?<v@?i@?>")
        self.assertEqual(with_args.status, STATUS_OK)
        params = with_args.type.signature.parameters
        self.assertEqual([item.raw for item in params], ["i", "@?"])

        nested = parse_type_encoding("@?<@?<v@?>@?i>")
        self.assertEqual(nested.status, STATUS_OK)
        outer = nested.type.signature
        self.assertEqual(outer.return_type.kind, "block")
        self.assertEqual(outer.return_type.signature.return_type.symbol, "v")
        self.assertEqual(outer.self_type.raw, "@?")
        self.assertEqual([item.raw for item in outer.parameters], ["i"])

        invalid_self = parse_type_encoding("@?<v@i>")
        self.assertEqual(invalid_self.status, STATUS_INVALID)
        self.assertEqual(invalid_self.type.signature.return_type.symbol, "v")
        self.assertEqual(invalid_self.type.signature.self_type.raw, "@")
        self.assertEqual(invalid_self.type.signature.parameters[0].symbol, "i")
        self.assertIn("invalid_block_self", codes(invalid_self))

        missing_self = parse_type_encoding("@?<v>")
        self.assertEqual(missing_self.status, STATUS_INVALID)
        self.assertIsNone(missing_self.type.signature.self_type)
        self.assertEqual(codes(missing_self), ["missing_block_self"])

        empty_signature = parse_type_encoding("@?<>")
        self.assertEqual(empty_signature.status, STATUS_INVALID)
        self.assertIsNone(empty_signature.type.signature.return_type)
        self.assertEqual(codes(empty_signature), ["empty_block_signature"])

        truncated = parse_type_encoding("@?<v@?i")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertFalse(truncated.type.complete)
        self.assertFalse(truncated.type.signature.complete)
        self.assertEqual(truncated.type.signature.parameters[0].symbol, "i")
        self.assertEqual(codes(truncated), ["missing_block_close"])

        truncated_after_lt = parse_type_encoding("@?<")
        self.assertEqual(truncated_after_lt.status, STATUS_TRUNCATED)
        self.assertIsNone(truncated_after_lt.type.signature.return_type)

    def test_arrays(self):
        result = parse_type_encoding("[4i]")
        self.assertEqual(result.status, STATUS_OK)
        self.assertEqual(result.type.kind, "array")
        self.assertEqual(result.type.length, 4)
        self.assertEqual(result.type.length_text, "4")
        self.assertEqual(result.type.inner.symbol, "i")
        self.assertEqual(result.raw, "[4i]")

        zero = parse_type_encoding("[0i]")
        self.assertEqual(zero.status, STATUS_OK)
        self.assertEqual(zero.type.length, 0)

        nested = parse_type_encoding("[2[3d]]")
        self.assertEqual(nested.status, STATUS_OK)
        self.assertEqual(nested.type.inner.kind, "array")
        self.assertEqual(nested.type.inner.length, 3)
        self.assertEqual(nested.type.inner.inner.symbol, "d")

        structs = parse_type_encoding("[2{CGPoint=dd}]")
        self.assertEqual(structs.status, STATUS_OK)
        self.assertEqual(structs.type.inner.kind, "struct")
        self.assertEqual(structs.type.inner.tag, "CGPoint")

        truncated = parse_type_encoding("[4i")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertFalse(truncated.type.complete)
        self.assertEqual(truncated.type.inner.symbol, "i")
        self.assertEqual(truncated.raw, "[4i")
        self.assertEqual(codes(truncated), ["missing_array_close"])

        # Real AppKit data contains bracketed counts with no element type.
        # Preserve the array shape but do not invent an element type.
        missing_element = parse_type_encoding("[4]")
        self.assertEqual(missing_element.status, STATUS_UNKNOWN)
        self.assertEqual(missing_element.type.length, 4)
        self.assertIsNone(missing_element.type.inner)
        self.assertEqual(codes(missing_element), ["missing_array_element"])

        no_length = parse_type_encoding("[i]")
        self.assertEqual(no_length.status, STATUS_UNKNOWN)
        self.assertEqual(no_length.type.kind, "unknown")
        self.assertEqual(no_length.type.raw, "[i]")
        self.assertEqual(codes(no_length), ["unsupported_array_length"])

        no_length_truncated = parse_type_encoding("[i")
        self.assertEqual(no_length_truncated.status, STATUS_TRUNCATED)
        self.assertEqual(no_length_truncated.type.kind, "unknown")
        self.assertEqual(no_length_truncated.type.raw, "[i")
        self.assertFalse(no_length_truncated.type.complete)
        self.assertEqual(codes(no_length_truncated),
                         ["unsupported_array_length", "missing_array_close"])

        junk = parse_type_encoding("[4iX]")
        self.assertEqual(junk.status, STATUS_INVALID)
        self.assertEqual(junk.type.inner.symbol, "i")
        self.assertEqual(junk.type.unparsed, "X")
        self.assertEqual(junk.raw, "[4iX]")
        self.assertEqual(codes(junk), ["unexpected_array_content"])

        huge = parse_type_encoding("[" + "9" * 5000 + "i]")
        self.assertEqual(huge.status, STATUS_INVALID)
        self.assertIsNone(huge.type.length)
        self.assertEqual(huge.type.inner.symbol, "i")
        self.assertIn("invalid_array_length", codes(huge))
        self.assertEqual(huge.raw, "[" + "9" * 5000 + "i]")

    def test_structs_unions_and_field_names(self):
        point = parse_type_encoding("{CGPoint=dd}")
        self.assertEqual(point.status, STATUS_OK)
        self.assertEqual(point.type.kind, "struct")
        self.assertEqual(point.type.tag, "CGPoint")
        self.assertTrue(point.type.has_body)
        self.assertEqual([item.raw for item in point.type.members], ["d", "d"])
        self.assertTrue(point.type.complete)

        nested = parse_type_encoding("{CGRect={CGPoint=dd}{CGSize=dd}}")
        self.assertEqual(nested.status, STATUS_OK)
        self.assertEqual(nested.type.tag, "CGRect")
        self.assertEqual([item.tag for item in nested.type.members],
                         ["CGPoint", "CGSize"])

        opaque_body = parse_type_encoding("{__CFArray=}")
        self.assertEqual(opaque_body.status, STATUS_OK)
        self.assertEqual(opaque_body.type.tag, "__CFArray")
        self.assertTrue(opaque_body.type.has_body)
        self.assertEqual(opaque_body.type.members, ())

        forward = parse_type_encoding("{Foo}")
        self.assertEqual(forward.status, STATUS_OK)
        self.assertEqual(forward.type.tag, "Foo")
        self.assertFalse(forward.type.has_body)
        self.assertEqual(forward.raw, "{Foo}")

        anonymous = parse_type_encoding("{?=i}")
        self.assertEqual(anonymous.status, STATUS_OK)
        self.assertEqual(anonymous.type.tag, "?")
        self.assertEqual(anonymous.type.members[0].symbol, "i")

        union = parse_type_encoding("(U=if)")
        self.assertEqual(union.status, STATUS_OK)
        self.assertEqual(union.type.kind, "union")
        self.assertEqual(union.type.tag, "U")
        self.assertEqual([item.symbol for item in union.type.members],
                         ["i", "f"])

        template = parse_type_encoding("^{std::pair<int, int>=ii}")
        self.assertEqual(template.status, STATUS_OK)
        self.assertEqual(template.type.kind, "pointer")
        self.assertEqual(template.type.inner.kind, "struct")
        self.assertEqual(template.type.inner.tag, "std::pair<int, int>")
        self.assertEqual(len(template.type.inner.members), 2)

        named_fields = parse_type_encoding('{CGPoint="x"d"y"d}')
        self.assertEqual(named_fields.status, STATUS_OK)
        self.assertEqual([item.kind for item in named_fields.type.members],
                         ["field_name", "primitive", "field_name", "primitive"])
        self.assertEqual([item.name for item in named_fields.type.members
                          if item.kind == "field_name"], ["x", "y"])
        self.assertEqual(named_fields.type.members[0].raw, '"x"')

        vector = parse_type_encoding('{vector<id>="__begin_"^@"__end_"^@""{?="__cap_"^@}}')
        self.assertEqual(vector.status, STATUS_OK)
        self.assertEqual([m.raw for m in vector.type.members],
                         ['"__begin_"', '^@', '"__end_"', '^@', '""', '{?="__cap_"^@}'])
        union = parse_type_encoding('(U="a"r^^@"b"@"Class<P>""c"@"Last")')
        self.assertEqual([m.raw for m in union.type.members],
                         ['"a"', 'r^^@', '"b"', '@"Class<P>"', '"c"', '@"Last"'])

        truncated = parse_type_encoding("{Foo=ii")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertFalse(truncated.type.complete)
        self.assertEqual(truncated.type.tag, "Foo")
        self.assertEqual([item.symbol for item in truncated.type.members],
                         ["i", "i"])
        self.assertEqual(truncated.raw, "{Foo=ii")
        self.assertEqual(codes(truncated), ["missing_record_close"])

        unclosed_name = parse_type_encoding('{X="x d}')
        self.assertEqual(unclosed_name.status, STATUS_TRUNCATED)
        self.assertEqual(unclosed_name.type.members[0].kind, "field_name")
        self.assertFalse(unclosed_name.type.members[0].complete)
        self.assertIn("unterminated_field_name", codes(unclosed_name))

        mismatched = parse_type_encoding("{X=i)}")
        self.assertEqual(mismatched.status, STATUS_INVALID)
        self.assertEqual([item.kind for item in mismatched.type.members],
                         ["primitive", "unknown"])
        self.assertEqual(mismatched.raw, "{X=i)}")
        self.assertEqual(codes(mismatched), ["mismatched_delimiter"])

        huge = parse_type_encoding("(U=" + "9" * 5000 + "i)")
        self.assertIsNone(huge.type.members[0].width)

    def test_bitfields_and_gnu_limitation(self):
        struct = parse_type_encoding("{S=b1b3i}")
        self.assertEqual(struct.status, STATUS_OK)
        members = struct.type.members
        self.assertEqual([item.kind for item in members],
                         ["bitfield", "bitfield", "primitive"])
        self.assertEqual([item.width for item in members[:2]], [1, 3])
        self.assertEqual([item.width_text for item in members[:2]], ["1", "3"])
        self.assertEqual(members[2].symbol, "i")

        standalone = parse_type_encoding("b12")
        self.assertEqual(standalone.status, STATUS_OK)
        self.assertEqual(standalone.type.kind, "bitfield")
        self.assertEqual(standalone.type.width, 12)

        truncated = parse_type_encoding("b")
        self.assertEqual(truncated.status, STATUS_TRUNCATED)
        self.assertEqual(truncated.type.kind, "bitfield")
        self.assertIsNone(truncated.type.width)
        self.assertFalse(truncated.type.complete)
        self.assertEqual(codes(truncated), ["missing_bitfield_width"])

        missing = parse_type_encoding("{X=bi}")
        self.assertEqual(missing.status, STATUS_INVALID)
        self.assertEqual([item.kind for item in missing.type.members],
                         ["bitfield", "primitive"])
        self.assertIn("missing_bitfield_width", codes(missing))

        # GNU runtime bitfields encode offset and type after the width.  The
        # trailing characters must not be silently folded into a NeXT bN field.
        gnu = parse_type_encoding("{X=b32i2}")
        self.assertEqual(gnu.status, STATUS_UNKNOWN)
        self.assertEqual(gnu.type.members[0].width, 32)
        self.assertEqual(gnu.type.members[1].kind, "primitive")
        self.assertEqual(gnu.type.members[2].kind, "unknown")
        self.assertEqual(gnu.type.members[2].raw, "2")

        huge = parse_type_encoding("b" + "9" * 5000)
        self.assertEqual(huge.status, STATUS_INVALID)
        self.assertIsNone(huge.type.width)
        self.assertIn("invalid_bitfield_width", codes(huge))

    def test_unknown_tokens_truncation_and_trailing_data(self):
        unknown = parse_type_encoding("X")
        self.assertEqual(unknown.status, STATUS_UNKNOWN)
        self.assertEqual(unknown.type.kind, "unknown")
        self.assertEqual(unknown.type.raw, "X")
        self.assertEqual(codes(unknown), ["unknown_token"])

        digits = parse_type_encoding("123")
        self.assertEqual(digits.status, STATUS_UNKNOWN)
        self.assertEqual(digits.type.kind, "unknown")
        self.assertEqual(digits.type.raw, "123")
        self.assertEqual(codes(digits), ["unexpected_digits"])

        trailing = parse_type_encoding("iX")
        self.assertEqual(trailing.status, STATUS_INVALID)
        self.assertEqual(trailing.type.symbol, "i")
        self.assertEqual(trailing.remainder, "X")
        self.assertEqual(trailing.raw, "iX")
        self.assertEqual(codes(trailing), ["trailing_data"])
        self.assertEqual(trailing.issues[0].offset, 1)
        self.assertEqual(trailing.issues[0].end, 2)

        empty = parse_type_encoding("")
        self.assertEqual(empty.status, STATUS_INVALID)
        self.assertIsNone(empty.type)
        self.assertEqual(empty.raw, "")
        self.assertEqual(codes(empty), ["empty_input"])

        with self.assertRaises(TypeError):
            parse_type_encoding(b"i")

    def test_deep_nesting_does_not_raise(self):
        raw = "[1" * 300 + "i" + "]" * 300
        result = parse_type_encoding(raw)
        self.assertEqual(result.raw, raw)
        self.assertNotEqual(result.status, STATUS_OK)
        self.assertIn("nesting_too_deep", codes(result))

    def test_to_dict_is_json_serializable(self):
        result = parse_type_encoding('@"NSTableView<NSTableViewDelegate>"')
        data = json.loads(json.dumps(result.to_dict()))
        self.assertEqual(data["raw"], result.raw)
        self.assertEqual(data["status"], STATUS_OK)
        self.assertEqual(data["type"]["kind"], "object")
        self.assertEqual(data["type"]["class_name"], "NSTableView")
        self.assertEqual(data["type"]["protocols"], ["NSTableViewDelegate"])
        self.assertEqual(data["issues"], [])
        plain = parse_type_encoding("i")
        self.assertEqual(json.loads(json.dumps(plain.to_dict()))["type"]["name"],
                         "int")


class MethodTypeEncodingTests(unittest.TestCase):
    def test_missing_return_type_preserves_frame_and_arguments(self):
        result = parse_method_type_encoding("16@0:8")
        self.assertEqual(result.status, STATUS_UNKNOWN)
        self.assertIsNone(result.return_type)
        self.assertEqual(result.frame_size, 16)
        self.assertEqual([arg.offset for arg in result.arguments], [0, 8])
        self.assertEqual([arg.type.symbol for arg in result.arguments], ["@", ":"])
        self.assertIn("missing_return_type", codes(result))
        self.assertEqual(result.remainder, "")

    @unittest.skipUnless(shutil.which("clang"), "clang is required for encoding fixture")
    def test_clang_omits_vector_return_encoding(self):
        source = (b"typedef float V4 __attribute__((ext_vector_type(4)));\n"
                  b"__attribute__((objc_root_class)) @interface Thing\n"
                  b"-(V4) vector;\n@end\n@implementation Thing\n"
                  b"-(V4) vector { V4 x = {0,0,0,0}; return x; }\n@end\n")
        command = ["clang", "-target", "x86_64-apple-macos14", "-S", "-emit-llvm",
                   "-x", "objective-c", "-o", "-", "-"]
        result = subprocess.run(command, input=source, capture_output=True, check=False)
        if result.returncode:
            self.skipTest("clang lacks an Apple Objective-C target")
        self.assertIn(b'c"16@0:8\\00"', result.stdout)
        self.assertEqual(parse_method_type_encoding("16@0:8").status, STATUS_UNKNOWN)

    def test_common_method_encodings(self):
        result = parse_method_type_encoding("v16@0:8")
        self.assertEqual(result.status, STATUS_OK)
        self.assertEqual(result.raw, "v16@0:8")
        self.assertEqual(result.return_type.symbol, "v")
        self.assertEqual(result.frame_size, 16)
        self.assertEqual(result.frame_size_text, "16")
        self.assertEqual([arg.type.raw for arg in result.arguments], ["@", ":"])
        self.assertEqual([arg.offset for arg in result.arguments], [0, 8])
        self.assertEqual([arg.raw for arg in result.arguments], ["@0", ":8"])
        self.assertEqual(result.remainder, "")

        object_return = parse_method_type_encoding("@24@0:8@16")
        self.assertEqual(object_return.status, STATUS_OK)
        self.assertEqual(object_return.return_type.kind, "object")
        self.assertEqual(object_return.frame_size, 24)
        self.assertEqual([arg.type.kind for arg in object_return.arguments],
                         ["object", "selector", "object"])
        self.assertEqual([arg.offset for arg in object_return.arguments],
                         [0, 8, 16])

        struct_return = parse_method_type_encoding(
            "{CGRect={CGPoint=dd}{CGSize=dd}}16@0:8")
        self.assertEqual(struct_return.status, STATUS_OK)
        self.assertEqual(struct_return.return_type.kind, "struct")
        self.assertEqual(struct_return.return_type.tag, "CGRect")
        self.assertEqual(struct_return.frame_size, 16)
        self.assertEqual([arg.offset for arg in struct_return.arguments], [0, 8])

        char_args = parse_method_type_encoding("c32@0:8i16c20c24c28")
        self.assertEqual(char_args.status, STATUS_OK)
        self.assertEqual([arg.type.raw for arg in char_args.arguments],
                         ["@", ":", "i", "c", "c", "c"])
        self.assertEqual([arg.offset for arg in char_args.arguments],
                         [0, 8, 16, 20, 24, 28])

    def test_observed_appkit_complex_encoding(self):
        raw = ("@24@0:8^{_NSModalSession=@@^{_NSModalSession}icqQcccsq@@"
               ":^vq@@?@c}16")
        result = parse_method_type_encoding(raw)
        self.assertEqual(result.status, STATUS_OK, result.issues)
        self.assertEqual(result.return_type.kind, "object")
        self.assertEqual(result.frame_size, 24)
        self.assertEqual(len(result.arguments), 3)
        self.assertEqual([arg.offset for arg in result.arguments], [0, 8, 16])
        pointer = result.arguments[2].type
        self.assertEqual(pointer.kind, "pointer")
        struct = pointer.inner
        self.assertEqual(struct.kind, "struct")
        self.assertEqual(struct.tag, "_NSModalSession")
        self.assertTrue(struct.has_body)
        self.assertEqual(struct.members[0].kind, "object")
        self.assertEqual(struct.members[1].kind, "object")
        self.assertEqual(struct.members[2].kind, "pointer")
        self.assertEqual(struct.members[2].inner.tag, "_NSModalSession")
        self.assertFalse(struct.members[2].inner.has_body)
        self.assertEqual(struct.members[-1].symbol, "c")
        serialized = json.loads(json.dumps(result.to_dict()))
        self.assertEqual(serialized["raw"], raw)
        self.assertEqual(serialized["arguments"][2]["type"]["kind"], "pointer")

    def test_qualifiers_and_block_arguments(self):
        qualified = parse_method_type_encoding("v20@0:8rn^i16")
        self.assertEqual(qualified.status, STATUS_OK)
        arg = qualified.arguments[2]
        self.assertEqual(arg.offset, 16)
        self.assertEqual(arg.type.kind, "qualified")
        self.assertEqual(arg.type.qualifiers, ("r", "n"))
        self.assertEqual(arg.type.inner.kind, "pointer")

        block = parse_method_type_encoding("@24@0:8@?16")
        self.assertEqual(block.status, STATUS_OK)
        self.assertEqual(block.arguments[2].type.kind, "block")
        self.assertEqual(block.arguments[2].offset, 16)

        extended = parse_method_type_encoding("@24@0:8@?<v@?i>16")
        self.assertEqual(extended.status, STATUS_OK)
        signature = extended.arguments[2].type.signature
        self.assertEqual(signature.return_type.symbol, "v")
        self.assertEqual(signature.parameters[0].symbol, "i")

    def test_gnu_register_hint_and_negative_offset(self):
        result = parse_method_type_encoding("v12@0:4i+8i-4")
        self.assertEqual(result.status, STATUS_OK)
        self.assertEqual([arg.offset for arg in result.arguments],
                         [0, 4, 8, -4])
        self.assertEqual([arg.register_hint for arg in result.arguments],
                         [False, False, True, False])
        self.assertEqual(result.arguments[3].offset_text, "-4")
        self.assertEqual(result.arguments[2].raw, "i+8")

    def test_unknown_return_and_arguments_preserved(self):
        result = parse_method_type_encoding("X16@0:8")
        self.assertEqual(result.status, STATUS_UNKNOWN)
        self.assertEqual(result.return_type.kind, "unknown")
        self.assertEqual(result.return_type.raw, "X")
        self.assertEqual(result.frame_size, 16)
        self.assertEqual([arg.offset for arg in result.arguments], [0, 8])
        self.assertEqual(codes(result), ["unknown_token"])
        self.assertEqual(result.raw, "X16@0:8")

        struct_arg = parse_method_type_encoding(
            "v24@0:8^{__CFArray=}16")
        self.assertEqual(struct_arg.status, STATUS_OK)
        self.assertEqual(struct_arg.arguments[2].type.inner.tag, "__CFArray")

    def test_method_truncation_and_malformed_input(self):
        empty = parse_method_type_encoding("")
        self.assertEqual(empty.status, STATUS_INVALID)
        self.assertIsNone(empty.return_type)
        self.assertEqual(codes(empty), ["empty_input"])

        no_frame_at_end = parse_method_type_encoding("v")
        self.assertEqual(no_frame_at_end.status, STATUS_TRUNCATED)
        self.assertEqual(no_frame_at_end.return_type.symbol, "v")
        self.assertIsNone(no_frame_at_end.frame_size)
        self.assertEqual(no_frame_at_end.remainder, "")
        self.assertEqual(codes(no_frame_at_end), ["missing_frame_size"])

        no_frame_before_type = parse_method_type_encoding("v@:")
        self.assertEqual(no_frame_before_type.status, STATUS_INVALID)
        self.assertEqual(no_frame_before_type.return_type.symbol, "v")
        self.assertEqual(no_frame_before_type.remainder, "@:")
        self.assertEqual(codes(no_frame_before_type), ["missing_frame_size"])

        missing_offset_at_end = parse_method_type_encoding("v16@0:")
        self.assertEqual(missing_offset_at_end.status, STATUS_TRUNCATED)
        self.assertEqual(len(missing_offset_at_end.arguments), 2)
        last = missing_offset_at_end.arguments[-1]
        self.assertEqual(last.type.kind, "selector")
        self.assertIsNone(last.offset)
        self.assertEqual(last.raw, ":")
        self.assertEqual(missing_offset_at_end.remainder, "")
        self.assertEqual(codes(missing_offset_at_end),
                         ["missing_argument_offset"])

        missing_offset_before_data = parse_method_type_encoding("v16@0:8iX16")
        self.assertEqual(missing_offset_before_data.status, STATUS_INVALID)
        self.assertEqual(len(missing_offset_before_data.arguments), 3)
        self.assertEqual(missing_offset_before_data.arguments[-1].type.symbol,
                         "i")
        self.assertIsNone(missing_offset_before_data.arguments[-1].offset)
        self.assertEqual(missing_offset_before_data.remainder, "X16")
        self.assertEqual(codes(missing_offset_before_data),
                         ["missing_argument_offset"])

        truncated_type = parse_method_type_encoding("v16@0:8^")
        self.assertEqual(truncated_type.status, STATUS_TRUNCATED)
        self.assertEqual(truncated_type.arguments[-1].type.kind, "pointer")
        self.assertIsNone(truncated_type.arguments[-1].type.inner)
        self.assertIsNone(truncated_type.arguments[-1].offset)
        self.assertIn("missing_pointee", codes(truncated_type))
        self.assertIn("missing_argument_offset", codes(truncated_type))

        huge_frame = parse_method_type_encoding("v" + "9" * 5000 + "@0:8")
        self.assertEqual(huge_frame.status, STATUS_INVALID)
        self.assertIsNone(huge_frame.frame_size)
        self.assertEqual([arg.offset for arg in huge_frame.arguments], [0, 8])
        self.assertIn("invalid_frame_size", codes(huge_frame))

        huge_offset = parse_method_type_encoding(
            "v16@0:8i" + "9" * 5000)
        self.assertEqual(huge_offset.status, STATUS_INVALID)
        self.assertIsNone(huge_offset.arguments[-1].offset)
        self.assertIn("invalid_argument_offset", codes(huge_offset))

        with self.assertRaises(TypeError):
            parse_method_type_encoding(b"v16@0:8")

    def test_method_to_dict(self):
        result = parse_method_type_encoding("v16@0:8")
        data = json.loads(json.dumps(result.to_dict()))
        self.assertEqual(data["frame_size"], 16)
        self.assertEqual(data["return_type"]["raw"], "v")
        self.assertEqual(len(data["arguments"]), 2)
        self.assertEqual(data["arguments"][1]["offset"], 8)
        self.assertEqual(data["issues"], [])


@unittest.skipUnless(
    os.environ.get("OBJC_TEST_CACHE") and os.environ.get("OBJC_TEST_IMAGE"),
    "set OBJC_TEST_CACHE and OBJC_TEST_IMAGE for Tahoe integration",
)
class TahoeIntegrationTests(unittest.TestCase):
    def test_appkit_method_type_encodings(self):
        """Open the cache once, collect NSApplication types, parse after close."""
        from cache import CacheSet
        from inventory import inventory
        from macho import MachO
        from methods import decode

        image = MachO(pathlib.Path(os.environ["OBJC_TEST_IMAGE"]).read_bytes())
        classes = {item["name"]: item for item in inventory(image)["classes"]}
        app = classes["NSApplication"]
        with CacheSet(os.environ["OBJC_TEST_CACHE"]) as cache:
            encodings = []
            for item in (app, app["metaclass"]):
                pointer = int(item["methods_address"], 16)
                for method_list in decode(cache, pointer)["lists"]:
                    encodings.extend(method["types"]
                                     for method in method_list["methods"])
        self.assertTrue(encodings)
        for raw in encodings:
            result = parse_method_type_encoding(raw)
            self.assertEqual(result.status, STATUS_OK, (raw, result.issues))
            self.assertEqual(result.raw, raw)
            self.assertEqual(result.remainder, "")


if __name__ == "__main__":
    unittest.main()
