#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Parse Apple Objective-C type and method type encodings.

The grammar follows Clang's ``@encode`` output and the Apple runtime's method
encoding layout (the NeXT/Apple ABI, not the GNU bitfield form):

    type       := qualifier* base
    qualifier  := 'r' | 'n' | 'N' | 'o' | 'O' | 'R' | 'V' | 'A'
    base       := primitive | '^' type | 'j' type
                | '@' | '?' | '@?' block-signature?
                | '@"' object-body '"'
                | '[' digits type ']'
                | '{' tag ('=' members?)? '}' | '(' tag ('=' members?)? ')'
                | 'b' digits
    members    := (field-name | type)*
    field-name := '"' text '"'
    object-body:= class-name? ('<' protocol '>')*
    block-sig  := '<' type '@?' type* '>'
    method     := type digits (type '+'? '-'? digits)*

Every parser returns both the original raw string and a structured tree.  The
parser never drops input: unknown constructs become explicit ``unknown`` nodes
and malformed or truncated constructs keep their partial tree, raw span, and
diagnostics.  Overall status precedence is truncated > invalid > unknown > ok.

Apple's runtime does not define a single fixed size for ``l``/``L`` (32-bit on
LP64 output, 64-bit on ILP32 output); this module therefore reports the C type
name without guessing pointer-size-dependent widths.  The grammar is the
Apple/NeXT grammar: GNU runtime bitfields such as ``b32i2`` are not silently
treated as Apple ``b32`` followed by an unrelated type; their extra characters
are reported as unknown/invalid rather than guessed.
"""

from typing import NamedTuple, Optional, Tuple

__all__ = [
    "STATUS_OK", "STATUS_UNKNOWN", "STATUS_TRUNCATED", "STATUS_INVALID",
    "PRIMITIVE_TYPES", "QUALIFIERS", "TypeNode", "BlockSignature",
    "ArgumentEncoding", "EncodingIssue", "TypeParseResult",
    "MethodTypeParseResult", "parse_type_encoding",
    "parse_method_type_encoding",
]

STATUS_OK = "ok"
STATUS_UNKNOWN = "unknown"
STATUS_TRUNCATED = "truncated"
STATUS_INVALID = "invalid"

# Single-character scalar encodings emitted by Clang for Apple targets.
PRIMITIVE_TYPES = {
    "c": "char",
    "i": "int",
    "s": "short",
    "l": "long (legacy encoding; width depends on target)",
    "q": "long long",
    "C": "unsigned char",
    "I": "unsigned int",
    "S": "unsigned short",
    "L": "unsigned long (legacy encoding; width depends on target)",
    "Q": "unsigned long long",
    "f": "float",
    "d": "double",
    "D": "long double",
    "B": "bool",
    "v": "void",
    "*": "char *",
    "t": "__int128",
    "T": "unsigned __int128",
}

QUALIFIERS = {
    "r": "const",
    "n": "in",
    "N": "inout",
    "o": "out",
    "O": "bycopy",
    "R": "byref",
    "V": "oneway",
    "A": "atomic",
}

_SPECIAL_TYPES = {
    "#": ("class", "Class"),
    ":": ("selector", "SEL"),
    "?": ("function", "function type (also used as unknown type)"),
}

_MAX_DEPTH = 128


class TypeNode(NamedTuple):
    """One parsed type-encoding node, with exact raw span in its input."""

    kind: str
    raw: str
    start: int
    end: int
    complete: bool = True
    symbol: Optional[str] = None
    name: Optional[str] = None
    qualifiers: Tuple[str, ...] = ()
    inner: Optional["TypeNode"] = None
    length: Optional[int] = None
    length_text: Optional[str] = None
    tag: Optional[str] = None
    has_body: bool = False
    members: Tuple["TypeNode", ...] = ()
    class_name: Optional[str] = None
    protocols: Tuple[str, ...] = ()
    quoted_content: Optional[str] = None
    signature: Optional["BlockSignature"] = None
    width: Optional[int] = None
    width_text: Optional[str] = None
    unparsed: Optional[str] = None
    detail: Optional[str] = None


class BlockSignature(NamedTuple):
    """Extended block signature ``<return @? parameters...>``."""

    raw: str
    return_type: Optional[TypeNode]
    self_type: Optional[TypeNode]
    parameters: Tuple[TypeNode, ...] = ()
    complete: bool = True


class ArgumentEncoding(NamedTuple):
    """One argument from a method type encoding (including self and _cmd)."""

    raw: str
    type: TypeNode
    offset: Optional[int]
    offset_text: Optional[str]
    register_hint: bool = False


class EncodingIssue(NamedTuple):
    """Diagnostic preserving the exact input span that triggered it."""

    code: str
    offset: int
    end: int
    message: str


class TypeParseResult(NamedTuple):
    """Result of parsing one ``@encode`` type string."""

    raw: str
    type: Optional[TypeNode]
    status: str
    issues: Tuple[EncodingIssue, ...] = ()
    remainder: str = ""

    def to_dict(self):
        return {
            "raw": self.raw,
            "status": self.status,
            "type": _node_to_dict(self.type) if self.type is not None else None,
            "issues": [_issue_to_dict(issue) for issue in self.issues],
            "remainder": self.remainder,
        }


class MethodTypeParseResult(NamedTuple):
    """Result of parsing a method type string such as ``v16@0:8``."""

    raw: str
    return_type: Optional[TypeNode]
    frame_size: Optional[int]
    frame_size_text: Optional[str]
    arguments: Tuple[ArgumentEncoding, ...] = ()
    status: str = STATUS_OK
    issues: Tuple[EncodingIssue, ...] = ()
    remainder: str = ""

    def to_dict(self):
        return {
            "raw": self.raw,
            "status": self.status,
            "return_type": (_node_to_dict(self.return_type)
                            if self.return_type is not None else None),
            "frame_size": self.frame_size,
            "frame_size_text": self.frame_size_text,
            "arguments": [_argument_to_dict(arg) for arg in self.arguments],
            "issues": [_issue_to_dict(issue) for issue in self.issues],
            "remainder": self.remainder,
        }


def _node_to_dict(node):
    result = {
        "kind": node.kind,
        "raw": node.raw,
        "start": node.start,
        "end": node.end,
        "complete": node.complete,
    }
    if node.symbol is not None:
        result["symbol"] = node.symbol
    if node.name is not None:
        result["name"] = node.name
    if node.qualifiers:
        result["qualifiers"] = list(node.qualifiers)
    if node.inner is not None:
        result["inner"] = _node_to_dict(node.inner)
    if node.length is not None or node.length_text is not None:
        result["length"] = node.length
        result["length_text"] = node.length_text
    if node.tag is not None:
        result["tag"] = node.tag
    if node.kind in ("struct", "union"):
        result["has_body"] = node.has_body
        result["members"] = [_node_to_dict(member) for member in node.members]
    if node.class_name is not None:
        result["class_name"] = node.class_name
    if node.protocols:
        result["protocols"] = list(node.protocols)
    if node.quoted_content is not None:
        result["quoted_content"] = node.quoted_content
    if node.signature is not None:
        result["signature"] = _signature_to_dict(node.signature)
    if node.width is not None or node.width_text is not None:
        result["width"] = node.width
        result["width_text"] = node.width_text
    if node.unparsed is not None:
        result["unparsed"] = node.unparsed
    if node.detail is not None:
        result["detail"] = node.detail
    return result


def _signature_to_dict(signature):
    return {
        "raw": signature.raw,
        "return_type": (_node_to_dict(signature.return_type)
                        if signature.return_type is not None else None),
        "self_type": (_node_to_dict(signature.self_type)
                      if signature.self_type is not None else None),
        "parameters": [_node_to_dict(item) for item in signature.parameters],
        "complete": signature.complete,
    }


def _argument_to_dict(argument):
    return {
        "raw": argument.raw,
        "type": _node_to_dict(argument.type),
        "offset": argument.offset,
        "offset_text": argument.offset_text,
        "register_hint": argument.register_hint,
    }


def _issue_to_dict(issue):
    return {
        "code": issue.code,
        "offset": issue.offset,
        "end": issue.end,
        "message": issue.message,
    }


def _parse_uint(text):
    try:
        return int(text, 10)
    except (TypeError, ValueError):
        return None


class _Parser:
    def __init__(self, text):
        self.text = text
        self.pos = 0
        self.issues = []
        self.depth = 0
        self._unknown = False
        self._truncated = False
        self._invalid = False

    def _add_issue(self, code, start, end, message, status):
        self.issues.append(EncodingIssue(code, start, end, message))
        if status == STATUS_TRUNCATED:
            self._truncated = True
        elif status == STATUS_INVALID:
            self._invalid = True
        else:
            self._unknown = True

    def _status(self):
        if self._truncated:
            return STATUS_TRUNCATED
        if self._invalid:
            return STATUS_INVALID
        if self._unknown:
            return STATUS_UNKNOWN
        return STATUS_OK

    def _unknown_node(self, start, end, detail, complete=True, symbol=None):
        raw = self.text[start:end]
        return TypeNode("unknown", raw, start, end, complete=complete,
                        symbol=symbol, detail=detail)

    # -- delimited scanning -------------------------------------------------
    def _find_matching_close(self, start):
        """Find the matching closer for text[start], skipping quoted spans."""
        pairs = {"[": "]", "{": "}", "(": ")"}
        stack = []
        index = start
        length = len(self.text)
        while index < length:
            char = self.text[index]
            if char == '"':
                end = self.text.find('"', index + 1)
                if end < 0:
                    return None
                index = end + 1
                continue
            if char in pairs:
                stack.append(pairs[char])
            elif char in "])}":
                if not stack or stack[-1] != char:
                    return None
                stack.pop()
                if not stack:
                    return index
            index += 1
        return None

    # -- type parsing -------------------------------------------------------
    def parse_type(self, named_field=False):
        if self.pos >= len(self.text):
            return None
        if self.depth >= _MAX_DEPTH:
            start = self.pos
            char = self.text[start]
            self.pos += 1
            self._add_issue("nesting_too_deep", start, self.pos,
                            "type nesting exceeds parser depth limit",
                            STATUS_INVALID)
            return self._unknown_node(start, self.pos, "nesting too deep",
                                      complete=False, symbol=char)
        self.depth += 1
        try:
            return self._parse_type_inner(named_field)
        finally:
            self.depth -= 1

    def _parse_type_inner(self, named_field):
        text = self.text
        start = self.pos
        char = text[start]

        if char in QUALIFIERS:
            qualifiers = []
            while self.pos < len(text) and text[self.pos] in QUALIFIERS:
                qualifiers.append(text[self.pos])
                self.pos += 1
            inner = self.parse_type(named_field)
            if inner is None:
                self._add_issue("missing_qualified_type", start, self.pos,
                                "qualifier is not followed by a type",
                                STATUS_TRUNCATED)
                return TypeNode("qualified", text[start:self.pos], start,
                                self.pos, complete=False,
                                qualifiers=tuple(qualifiers), inner=None)
            return TypeNode("qualified", text[start:inner.end], start,
                            inner.end, complete=inner.complete,
                            qualifiers=tuple(qualifiers), inner=inner)

        if char == "^":
            self.pos += 1
            # Preserve enclosing field, offset and aggregate boundaries.
            if self.pos < len(text) and text[self.pos] in '0123456789])}>"+-':
                self._add_issue("missing_pointee", start, self.pos,
                                "pointer is missing its pointee type",
                                STATUS_UNKNOWN)
                return TypeNode("pointer", text[start:self.pos], start,
                                self.pos, complete=False, inner=None)
            if self.pos >= len(text):
                self._add_issue("missing_pointee", start, self.pos,
                                "pointer is missing its pointee type",
                                STATUS_TRUNCATED)
                return TypeNode("pointer", text[start:self.pos], start,
                                self.pos, complete=False, inner=None)
            inner = self.parse_type(named_field)
            return TypeNode("pointer", text[start:inner.end], start,
                            inner.end, complete=inner.complete, inner=inner)

        if char == "j":
            self.pos += 1
            if self.pos >= len(text):
                self._add_issue("missing_complex_base", start, self.pos,
                                "complex type is missing its element type",
                                STATUS_TRUNCATED)
                return TypeNode("complex", text[start:self.pos], start,
                                self.pos, complete=False, inner=None)
            inner = self.parse_type(named_field)
            return TypeNode("complex", text[start:inner.end], start,
                            inner.end, complete=inner.complete, inner=inner)

        if char == "@":
            return self._parse_object(named_field)

        if char == "b":
            return self._parse_bitfield()

        if char == "[":
            return self._parse_array()

        if char in "{(":
            return self._parse_record(char)

        if char in PRIMITIVE_TYPES:
            self.pos += 1
            return TypeNode("primitive", char, start, self.pos,
                            symbol=char, name=PRIMITIVE_TYPES[char])

        if char in _SPECIAL_TYPES:
            kind, name = _SPECIAL_TYPES[char]
            self.pos += 1
            return TypeNode(kind, char, start, self.pos,
                            symbol=char, name=name)

        if char == " ":
            self.pos += 1
            detail = "Clang did not encode the concrete builtin type"
            self._add_issue("opaque_builtin", start, self.pos, detail, STATUS_UNKNOWN)
            return TypeNode("opaque_builtin", char, start, self.pos,
                            complete=False, symbol=char, detail=detail)

        if "0" <= char <= "9":
            while self.pos < len(text) and "0" <= text[self.pos] <= "9":
                self.pos += 1
            self._add_issue("unexpected_digits", start, self.pos,
                            "digit sequence is not valid in type position",
                            STATUS_UNKNOWN)
            return self._unknown_node(start, self.pos,
                                      "decimal digits in type position",
                                      symbol=text[start])

        self.pos += 1
        self._add_issue("unknown_token", start, self.pos,
                        f"unknown type encoding character {char!r}",
                        STATUS_UNKNOWN)
        return self._unknown_node(start, self.pos, "unknown type token",
                                  symbol=char)

    # -- objects and blocks -------------------------------------------------
    def _parse_object(self, named_field):
        text = self.text
        start = self.pos
        self.pos += 1  # '@'

        if self.pos < len(text) and text[self.pos] == "?":
            self.pos += 1
            signature = None
            complete = True
            if self.pos < len(text) and text[self.pos] == "<":
                signature = self._parse_block_signature()
                complete = signature.complete
            return TypeNode("block", text[start:self.pos], start, self.pos,
                            complete=complete, symbol="@?",
                            signature=signature)

        if self.pos < len(text) and text[self.pos] == '"':
            self.pos += 1
            content_start = self.pos
            end_quote = text.find('"', self.pos)
            if end_quote < 0:
                content = text[content_start:]
                self.pos = len(text)
                self._add_issue("unterminated_object_name", start, self.pos,
                                "quoted object name has no closing quote",
                                STATUS_TRUNCATED)
                return TypeNode("object", text[start:self.pos], start,
                                self.pos, complete=False, symbol="@",
                                quoted_content=content,
                                detail="unterminated quoted object name")
            content = text[content_start:end_quote]
            self.pos = end_quote + 1
            # Bare id followed by the next quoted label in a named record.
            if (named_field and "<" not in content and ">" not in content
                    and self.pos < len(text)
                    and text[self.pos] in "^jrnNoORVA@[{(bcislqCISLQfdDBv*tT#:?"):
                self.pos = content_start - 1
                return TypeNode("object", "@", start, self.pos, symbol="@")
            class_name, protocols, malformed = self._parse_object_content(
                content)
            if malformed:
                self._add_issue("malformed_object_qualifiers",
                                content_start, end_quote,
                                "malformed class/protocol list in quoted "
                                "object encoding", STATUS_INVALID)
            return TypeNode("object", text[start:self.pos], start, self.pos,
                            symbol="@", class_name=class_name,
                            protocols=protocols, quoted_content=content)

        return TypeNode("object", "@", start, self.pos, symbol="@")

    @staticmethod
    def _parse_object_content(content):
        if content == "":
            return None, (), True
        class_name = None
        index = 0
        if not content.startswith("<"):
            first_angle = content.find("<")
            if first_angle < 0:
                class_name = content
                index = len(content)
            else:
                class_name = content[:first_angle]
                index = first_angle
        protocols = []
        while index < len(content):
            if content[index] != "<":
                return class_name, tuple(protocols), True
            end = content.find(">", index + 1)
            if end < 0:
                return class_name, tuple(protocols), True
            protocol = content[index + 1:end]
            if not protocol or "<" in protocol:
                return class_name, tuple(protocols), True
            protocols.append(protocol)
            index = end + 1
        return class_name, tuple(protocols), False

    def _parse_block_signature(self):
        text = self.text
        start = self.pos
        self.pos += 1  # '<'

        if self.pos >= len(text):
            self._add_issue("missing_block_close", start, self.pos,
                            "block signature is missing closing '>'",
                            STATUS_TRUNCATED)
            return BlockSignature(text[start:self.pos], None, None, (),
                                  complete=False)
        if text[self.pos] == ">":
            self.pos += 1
            self._add_issue("empty_block_signature", start, self.pos,
                            "block signature is empty", STATUS_INVALID)
            return BlockSignature(text[start:self.pos], None, None, (),
                                  complete=True)

        return_type = self.parse_type()
        if self.pos >= len(text):
            self._add_issue("missing_block_close", start, self.pos,
                            "block signature is missing self and closing '>'",
                            STATUS_TRUNCATED)
            return BlockSignature(text[start:self.pos], return_type, None,
                                  (), complete=False)
        if text[self.pos] == ">":
            self.pos += 1
            self._add_issue("missing_block_self", start, self.pos,
                            "block signature is missing its '@?' self type",
                            STATUS_INVALID)
            return BlockSignature(text[start:self.pos], return_type, None,
                                  (), complete=True)

        self_type = self.parse_type()
        if not (self_type is not None and self_type.kind == "block"
                and self_type.signature is None and self_type.raw == "@?"):
            bad_start = self_type.start if self_type is not None else self.pos
            bad_end = self_type.end if self_type is not None else self.pos + 1
            self._add_issue("invalid_block_self", bad_start, bad_end,
                            "block signature self type must be '@?'",
                            STATUS_INVALID)

        parameters = []
        while self.pos < len(text) and text[self.pos] != ">":
            parameter = self.parse_type()
            if parameter is None:
                break
            parameters.append(parameter)

        closed = False
        if self.pos < len(text) and text[self.pos] == ">":
            self.pos += 1
            closed = True
        else:
            self._add_issue("missing_block_close", start, self.pos,
                            "block signature is missing closing '>'",
                            STATUS_TRUNCATED)
        complete = (closed and return_type is not None
                    and return_type.complete and self_type is not None
                    and self_type.complete
                    and all(item.complete for item in parameters))
        return BlockSignature(text[start:self.pos], return_type, self_type,
                              tuple(parameters), complete=complete)

    # -- arrays, records, bitfields ----------------------------------------
    def _parse_array(self):
        text = self.text
        start = self.pos
        self.pos += 1  # '['
        digits_start = self.pos
        while self.pos < len(text) and "0" <= text[self.pos] <= "9":
            self.pos += 1
        length_text = text[digits_start:self.pos]

        if not length_text:
            self._add_issue("unsupported_array_length", start, self.pos,
                            "array encoding has no decimal element count",
                            STATUS_UNKNOWN)
            close = self._find_matching_close(start)
            if close is None:
                self.pos = len(text)
                self._add_issue("missing_array_close", start, self.pos,
                                "array encoding is missing closing ']'",
                                STATUS_TRUNCATED)
                return self._unknown_node(
                    start, self.pos, "array without element count or close",
                    complete=False, symbol="[")
            self.pos = close + 1
            return self._unknown_node(
                start, self.pos, "array without element count", symbol="[")

        length_end = self.pos
        length = _parse_uint(length_text)
        if length is None:
            self._add_issue("invalid_array_length", digits_start, length_end,
                            "array length is not a valid decimal integer",
                            STATUS_INVALID)

        if self.pos >= len(text):
            self._add_issue("missing_array_close", start, self.pos,
                            "array is missing its element and closing ']'",
                            STATUS_TRUNCATED)
            return TypeNode("array", text[start:self.pos], start, self.pos,
                            complete=False, symbol="[", length=length,
                            length_text=length_text, inner=None)

        if text[self.pos] == "]":
            self.pos += 1
            self._add_issue("missing_array_element", start, self.pos,
                            "array has no element type; refusing to guess it",
                            STATUS_UNKNOWN)
            return TypeNode("array", text[start:self.pos], start, self.pos,
                            symbol="[", length=length,
                            length_text=length_text, inner=None,
                            detail="missing array element type")

        element = self.parse_type()
        if self.pos < len(text) and text[self.pos] == "]":
            self.pos += 1
            return TypeNode("array", text[start:self.pos], start, self.pos,
                            complete=element.complete, symbol="[",
                            length=length, length_text=length_text,
                            inner=element)

        close = self._find_matching_close(start)
        if close is None:
            unparsed = text[self.pos:]
            self.pos = len(text)
            self._add_issue("missing_array_close", start, self.pos,
                            "array encoding is missing closing ']'",
                            STATUS_TRUNCATED)
            return TypeNode("array", text[start:self.pos], start, self.pos,
                            complete=False, symbol="[", length=length,
                            length_text=length_text, inner=element,
                            unparsed=unparsed)
        unparsed = text[self.pos:close]
        self._add_issue("unexpected_array_content", self.pos, close,
                        "unexpected characters before array closing ']'",
                        STATUS_INVALID)
        self.pos = close + 1
        return TypeNode("array", text[start:self.pos], start, self.pos,
                        complete=element.complete, symbol="[",
                        length=length, length_text=length_text,
                        inner=element, unparsed=unparsed)

    def _parse_record(self, open_char):
        text = self.text
        start = self.pos
        close_char = "}" if open_char == "{" else ")"
        kind = "struct" if open_char == "{" else "union"
        self.pos += 1  # '{' or '('

        tag_start = self.pos
        angle_depth = 0
        while self.pos < len(text):
            char = text[self.pos]
            if char == "<":
                angle_depth += 1
            elif char == ">" and angle_depth:
                angle_depth -= 1
            elif angle_depth == 0 and (char == "=" or char == close_char):
                break
            self.pos += 1
        tag = text[tag_start:self.pos]

        if self.pos >= len(text):
            self._add_issue("missing_record_close", start, self.pos,
                            f"{kind} encoding is missing closing "
                            f"{close_char!r}", STATUS_TRUNCATED)
            return TypeNode(kind, text[start:self.pos], start, self.pos,
                            complete=False, tag=tag, has_body=False)

        if text[self.pos] == close_char:
            self.pos += 1
            return TypeNode(kind, text[start:self.pos], start, self.pos,
                            tag=tag, has_body=False)

        self.pos += 1  # '='
        members = []
        closed = False
        while self.pos < len(text):
            char = text[self.pos]
            if char == close_char:
                self.pos += 1
                closed = True
                break
            if char == '"':
                quote_start = self.pos
                content_start = self.pos + 1
                end_quote = text.find('"', content_start)
                if end_quote < 0:
                    content = text[content_start:]
                    self.pos = len(text)
                    self._add_issue("unterminated_field_name", quote_start,
                                    self.pos,
                                    "quoted field name has no closing quote",
                                    STATUS_TRUNCATED)
                    members.append(TypeNode(
                        "field_name", text[quote_start:self.pos], quote_start,
                        self.pos, complete=False, name=content,
                        detail="unterminated field name"))
                    closed = False
                    break
                self.pos = end_quote + 1
                members.append(TypeNode(
                    "field_name", text[quote_start:self.pos], quote_start,
                    self.pos, name=text[content_start:end_quote]))
                continue
            if char in "])}":
                bad_start = self.pos
                self.pos += 1
                self._add_issue("mismatched_delimiter", bad_start, self.pos,
                                f"unexpected closing {char!r} in {kind} body",
                                STATUS_INVALID)
                members.append(self._unknown_node(
                    bad_start, self.pos, "mismatched closing delimiter",
                    complete=False, symbol=char))
                continue
            member = self.parse_type(bool(members and members[-1].kind == "field_name"))
            if member is None:
                break
            members.append(member)

        if not closed:
            self._add_issue("missing_record_close", start, self.pos,
                            f"{kind} encoding is missing closing "
                            f"{close_char!r}", STATUS_TRUNCATED)
        return TypeNode(kind, text[start:self.pos], start, self.pos,
                        complete=closed, tag=tag, has_body=True,
                        members=tuple(members))

    def _parse_bitfield(self):
        text = self.text
        start = self.pos
        self.pos += 1  # 'b'
        digits_start = self.pos
        while self.pos < len(text) and "0" <= text[self.pos] <= "9":
            self.pos += 1
        width_text = text[digits_start:self.pos]
        if not width_text:
            status = STATUS_TRUNCATED if self.pos >= len(text) else STATUS_INVALID
            message = ("bitfield is missing its decimal width"
                       if self.pos >= len(text)
                       else "bitfield width is not a decimal number")
            self._add_issue("missing_bitfield_width", start, self.pos,
                            message, status)
            return TypeNode("bitfield", text[start:self.pos], start, self.pos,
                            complete=False, symbol="b", width=None,
                            width_text=width_text,
                            detail="missing bitfield width")
        width = _parse_uint(width_text)
        if width is None:
            self._add_issue("invalid_bitfield_width", digits_start, self.pos,
                            "bitfield width is not a valid decimal integer",
                            STATUS_INVALID)
        return TypeNode("bitfield", text[start:self.pos], start, self.pos,
                        symbol="b", width=width, width_text=width_text)

    # -- method type encodings ---------------------------------------------
    def parse_method(self):
        text = self.text
        if not text:
            self._add_issue("empty_input", 0, 0,
                            "empty method type encoding", STATUS_INVALID)
            return MethodTypeParseResult("", None, None, None, (), self._status(),
                                         tuple(self.issues), "")

        if "0" <= text[0] <= "9":
            # Clang may omit an unencodable return type (for example an
            # extended vector) while still emitting frame and argument offsets.
            # The bytes do not identify which source type was omitted.
            return_type = None
            self._add_issue("missing_return_type", 0, 0,
                            "return type encoding is absent; source type is unknown",
                            STATUS_UNKNOWN)
        else:
            return_type = self.parse_type()
        frame_start = self.pos
        while self.pos < len(text) and "0" <= text[self.pos] <= "9":
            self.pos += 1
        frame_text = text[frame_start:self.pos]
        if not frame_text:
            status = STATUS_TRUNCATED if self.pos >= len(text) else STATUS_INVALID
            self._add_issue("missing_frame_size", frame_start, self.pos,
                            "method type encoding is missing frame size digits",
                            status)
            return MethodTypeParseResult(
                text, return_type, None, None, (), self._status(),
                tuple(self.issues), text[self.pos:])

        frame_size = _parse_uint(frame_text)
        if frame_size is None:
            self._add_issue("invalid_frame_size", frame_start, self.pos,
                            "method frame size is not a valid decimal integer",
                            STATUS_INVALID)

        arguments = []
        while self.pos < len(text):
            argument_start = self.pos
            argument_type = self.parse_type()
            if argument_type is None:
                break

            register_hint = False
            if self.pos < len(text) and text[self.pos] == "+":
                register_hint = True
                self.pos += 1

            negative = False
            if self.pos < len(text) and text[self.pos] == "-":
                negative = True
                self.pos += 1

            digits_start = self.pos
            while self.pos < len(text) and "0" <= text[self.pos] <= "9":
                self.pos += 1
            offset_text = text[digits_start:self.pos]
            if not offset_text:
                status = (STATUS_TRUNCATED if self.pos >= len(text)
                          else STATUS_INVALID)
                self._add_issue("missing_argument_offset", digits_start,
                                self.pos,
                                "method argument is missing its decimal offset",
                                status)
                arguments.append(ArgumentEncoding(
                    text[argument_start:self.pos], argument_type, None, None,
                    register_hint))
                return MethodTypeParseResult(
                    text, return_type, frame_size, frame_text, tuple(arguments),
                    self._status(), tuple(self.issues), text[self.pos:])

            offset_value = _parse_uint(offset_text)
            offset = None
            signed_text = ("-" if negative else "") + offset_text
            if offset_value is None:
                self._add_issue("invalid_argument_offset", digits_start,
                                self.pos,
                                "method argument offset is not a valid decimal "
                                "integer", STATUS_INVALID)
            else:
                offset = -offset_value if negative else offset_value
            arguments.append(ArgumentEncoding(
                text[argument_start:self.pos], argument_type, offset,
                signed_text, register_hint))

        return MethodTypeParseResult(
            text, return_type, frame_size, frame_text, tuple(arguments),
            self._status(), tuple(self.issues), text[self.pos:])


def parse_type_encoding(raw):
    """Parse one Objective-C type encoding (the output of ``@encode``).

    ``raw`` is always preserved in the result.  The single type is available as
    ``result.type``; any trailing input is reported in ``result.remainder`` and
    as a ``trailing_data`` issue instead of being discarded.
    """
    if not isinstance(raw, str):
        raise TypeError("type encoding must be a str")
    parser = _Parser(raw)
    if not raw:
        parser._add_issue("empty_input", 0, 0, "empty type encoding",
                          STATUS_INVALID)
        return TypeParseResult(raw, None, parser._status(),
                               tuple(parser.issues), "")
    node = parser.parse_type()
    remainder_start = parser.pos
    if parser.pos < len(raw):
        parser._add_issue("trailing_data", parser.pos, len(raw),
                          "unexpected data after the first type",
                          STATUS_INVALID)
    remainder = raw[remainder_start:]
    return TypeParseResult(raw, node, parser._status(),
                           tuple(parser.issues), remainder)


def parse_method_type_encoding(raw):
    """Parse an Apple method type encoding with frame size and arg offsets.

    Example: ``v24@0:8@16`` has return type ``void``, frame size 24, and
    arguments ``@`` (offset 0), ``:`` (offset 8), and ``@`` (offset 16).  A
    missing frame size or argument offset is reported as truncated at end of
    input and invalid when followed by unexpected data.
    """
    if not isinstance(raw, str):
        raise TypeError("method type encoding must be a str")
    parser = _Parser(raw)
    return parser.parse_method()
