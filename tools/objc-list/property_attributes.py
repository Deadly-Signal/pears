#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Decode Objective-C property attribute strings from objc4 metadata.

The runtime stores a property's attributes as a comma-delimited C string.  The
format originates in Clang's ``ASTContext::getObjCEncodingForPropertyDecl`` and
is exposed by ``property_getAttributes()``:

* ``T<encoding>`` - property type encoding (may contain quoted class/protocol
  names and nested ``[]``, ``{}``, ``()`` and ``<>`` encodings)
* ``R`` - readonly
* ``C`` - copy
* ``&`` - retain/strong
* ``N`` - nonatomic
* ``G<name>`` - custom getter selector
* ``S<name>`` - custom setter selector
* ``D`` - dynamic
* ``W`` - weak
* ``P`` - garbage-collectable (legacy)
* ``?`` - optional protocol property
* ``V<name>`` - backing ivar name

The objc4 runtime's own ``iteratePropertyAttributes()`` simply splits on every
comma.  Real Clang encodings can quote names or nest record/aggregate types, so
this module scans separators while respecting quotes and nested delimiters.

The decoder is deliberately total and never guesses: malformed, empty,
truncated, and duplicate input is reported through explicit statuses and
``issues`` while every raw token remains available in ``attributes``.
"""

from __future__ import annotations

import json
import sys

STATUS_OK = "ok"
STATUS_EMPTY = "empty"
STATUS_MALFORMED = "malformed"
STATUS_TRUNCATED = "truncated"
STATUS_DUPLICATE = "duplicate"

# Single-character attributes that carry no value.
_FLAG_ATTRIBUTES = {
    "R": "readonly",
    "C": "copy",
    "&": "retain",
    "N": "nonatomic",
    "D": "dynamic",
    "W": "weak",
    "P": "gc_collectable",
    "?": "optional",
}

# Single-character attributes followed by a value.
_VALUE_ATTRIBUTES = {
    "T": ("type_encoding", "type"),
    "G": ("getter", "getter"),
    "S": ("setter", "setter"),
    "V": ("ivar", "ivar"),
}

_OPENERS = {"[": "]", "{": "}", "(": ")", "<": ">"}
_CLOSERS = {value: key for key, value in _OPENERS.items()}
_QUOTES = ('"', "'")


def _issue(kind, code, message, **extra):
    result = {"kind": kind, "code": code, "message": message}
    result.update(extra)
    return result


def _empty_result(raw, issues):
    return {
        "raw": raw,
        "status": STATUS_EMPTY,
        "valid": False,
        "issues": issues,
        "type_encoding": None,
        "attributes": [],
        "readonly": False,
        "copy": False,
        "retain": False,
        "nonatomic": False,
        "dynamic": False,
        "weak": False,
        "gc_collectable": False,
        "optional": False,
        "getter": None,
        "setter": None,
        "ivar": None,
        "unknown": [],
        "duplicates": [],
    }


def _scan_tokens(raw):
    """Split on top-level commas, respecting quotes and nested delimiters.

    Returns ``(tokens, issues)``.  Closing delimiters are matched as a stack so
    a comma inside ``T^{Foo={Bar=ii}}`` is never treated as an attribute
    separator.  Structural problems are returned as issues and never raise.
    """
    tokens = []
    issues = []
    start = 0
    stack = []
    quote = None
    quote_start = None
    index = 0
    length = len(raw)

    while index < length:
        char = raw[index]
        if quote is not None:
            if char == "\\":
                if index + 1 >= length:
                    issues.append(_issue(
                        STATUS_TRUNCATED, "unterminated_quote",
                        "escaped end of string inside quoted name",
                        position=index))
                    index += 1
                    continue
                index += 2
                continue
            if char == quote:
                quote = None
                quote_start = None
            index += 1
            continue

        if char in _QUOTES:
            quote = char
            quote_start = index
            index += 1
            continue

        if char in _OPENERS:
            stack.append((char, index))
            index += 1
            continue

        if char in _CLOSERS:
            if not stack:
                issues.append(_issue(
                    STATUS_MALFORMED, "unexpected_closing_delimiter",
                    f"unexpected closing delimiter {char!r}",
                    position=index))
            else:
                opener, open_position = stack[-1]
                expected = _OPENERS[opener]
                if expected == char:
                    stack.pop()
                else:
                    issues.append(_issue(
                        STATUS_MALFORMED, "mismatched_delimiter",
                        f"delimiter {opener!r} at {open_position} closed by "
                        f"{char!r} at {index}",
                        position=index, opener_position=open_position))
                    # Discard the mismatched opener so one bad closer does not
                    # turn every following valid token into nested text.
                    stack.pop()
            index += 1
            continue

        if char == "," and not stack:
            tokens.append(raw[start:index])
            start = index + 1
            index += 1
            continue

        index += 1

    if quote is not None:
        issues.append(_issue(
            STATUS_TRUNCATED, "unterminated_quote",
            f"unterminated {quote} quote", position=quote_start))
    for opener, open_position in stack:
        issues.append(_issue(
            STATUS_TRUNCATED, "unclosed_delimiter",
            f"unclosed delimiter {opener!r}", position=open_position))

    tokens.append(raw[start:])
    return tokens, issues


def _split_quoted_token(token):
    """Return ``(name, value, ok)`` for a quoted attribute-name token."""
    quote = token[0]
    index = 1
    while index < len(token):
        char = token[index]
        if char == "\\":
            index += 2
            continue
        if char == quote:
            return token[1:index], token[index + 1:], True
        index += 1
    return None, token[1:], False


def parse_property_attributes(raw):
    """Decode one Objective-C property attribute string.

    ``raw`` is the runtime string (for example ``'T@"NSString",C,N,V_name'``).
    The returned dictionary always contains the original ``raw`` value, an
    overall ``status`` (``ok``, ``empty``, ``malformed``, ``truncated`` or
    ``duplicate``), a ``valid`` boolean, and a list of detailed ``issues``.
    Recognized fields are populated only from well-formed, non-duplicate
    occurrences; duplicates keep the first value and list every occurrence in
    ``duplicates``.  Unknown attributes are preserved verbatim in ``unknown``
    and in ``attributes``.

    ``type_encoding`` is the raw text after the leading ``T`` (for example
    ``'@"NSString"'`` or ``'{CGPoint=dd}'``), not a parsed type tree.
    """
    if raw is None:
        return _empty_result(
            None, [_issue(STATUS_EMPTY, "empty_input",
                          "property attribute string is None")])
    if not isinstance(raw, str):
        raise TypeError("property attribute string must be str or None")
    if raw == "":
        return _empty_result(
            raw, [_issue(STATUS_EMPTY, "empty_input",
                         "property attribute string is empty")])

    tokens, issues = _scan_tokens(raw)
    result = {
        "raw": raw,
        "status": STATUS_OK,
        "valid": True,
        "issues": issues,
        "type_encoding": None,
        "attributes": [],
        "readonly": False,
        "copy": False,
        "retain": False,
        "nonatomic": False,
        "dynamic": False,
        "weak": False,
        "gc_collectable": False,
        "optional": False,
        "getter": None,
        "setter": None,
        "ivar": None,
        "unknown": [],
        "duplicates": [],
    }
    seen = {}
    first_token = True

    for index, token in enumerate(tokens):
        if token == "":
            issues.append(_issue(
                STATUS_MALFORMED, "empty_attribute",
                "empty attribute between commas", index=index))
            first_token = False
            continue
        if token.strip() == "":
            issues.append(_issue(
                STATUS_MALFORMED, "blank_attribute",
                "whitespace-only attribute", index=index))
            first_token = False
            continue

        stripped = token
        if token != token.strip():
            issues.append(_issue(
                STATUS_MALFORMED, "surrounding_whitespace",
                "attribute has surrounding whitespace", index=index))
            stripped = token.strip()

        record = {"raw": token, "name": None, "value": "", "kind": "unknown"}
        name = None
        value = ""
        kind = "unknown"

        if stripped[0] in _QUOTES:
            name, value, closed = _split_quoted_token(stripped)
            if not closed:
                # _scan_tokens already reported the unterminated quote.
                issues.append(_issue(
                    STATUS_TRUNCATED, "unterminated_quoted_name",
                    "quoted attribute name has no closing quote",
                    index=index))
                record["raw_value"] = value
                result["attributes"].append(record)
                first_token = False
                continue
            if name == "":
                issues.append(_issue(
                    STATUS_MALFORMED, "empty_attribute_name",
                    "quoted attribute name is empty", index=index))
                record["raw_value"] = value
                result["attributes"].append(record)
                first_token = False
                continue
            kind = "unknown"
            record.update(name=name, value=value, kind=kind)
        else:
            name = stripped[0]
            value = stripped[1:]
            if name in _FLAG_ATTRIBUTES:
                if value:
                    issues.append(_issue(
                        STATUS_MALFORMED, "unexpected_attribute_value",
                        f"flag attribute {name!r} has trailing value {value!r}",
                        index=index, attribute=name, value=value))
                    record.update(name=name, value=value, kind="malformed")
                    result["attributes"].append(record)
                    first_token = False
                    continue
                kind = "flag"
            elif name in _VALUE_ATTRIBUTES:
                kind = _VALUE_ATTRIBUTES[name][1]
                if value == "":
                    issues.append(_issue(
                        STATUS_TRUNCATED, "missing_attribute_value",
                        f"attribute {name!r} has no value",
                        index=index, attribute=name))
                    record.update(name=name, value="", kind=kind)
                    result["attributes"].append(record)
                    first_token = False
                    continue
            else:
                kind = "unknown"
            record.update(name=name, value=value, kind=kind)

        # A property attribute string must begin with a T type encoding.
        if first_token and kind != "type":
            issues.append(_issue(
                STATUS_MALFORMED, "missing_type_attribute",
                "property attribute string does not start with a type (T)",
                index=index))
        elif not first_token and kind == "type":
            if result["type_encoding"] is None:
                issues.append(_issue(
                    STATUS_MALFORMED, "type_not_first",
                    "type (T) attribute appears after another attribute",
                    index=index))
            # Otherwise this is a duplicate T attribute; the duplicate issue
            # below reports it, and the first type encoding is preserved.

        result["attributes"].append(record)
        seen.setdefault(name, []).append(record)
        manifest = seen[name]
        if len(manifest) > 1:
            issues.append(_issue(
                STATUS_DUPLICATE, "duplicate_attribute",
                f"duplicate attribute {name!r}", index=index, attribute=name))

        # Only the very first well-formed type token supplies the encoding.
        if kind == "type" and first_token:
            result["type_encoding"] = value
        elif kind == "flag":
            result[_FLAG_ATTRIBUTES[name]] = True
        elif kind in ("getter", "setter", "ivar"):
            field = _VALUE_ATTRIBUTES[name][0]
            if len(manifest) == 1:
                result[field] = value
        elif kind == "unknown":
            result["unknown"].append({
                "raw": token,
                "name": name,
                "value": value,
            })

        first_token = False

    for name, records in seen.items():
        if len(records) > 1:
            result["duplicates"].append({
                "name": name,
                "values": [record["value"] for record in records],
                "raw": [record["raw"] for record in records],
            })

    issue_kinds = {issue["kind"] for issue in issues}
    if STATUS_MALFORMED in issue_kinds:
        result["status"] = STATUS_MALFORMED
    elif STATUS_TRUNCATED in issue_kinds:
        result["status"] = STATUS_TRUNCATED
    elif STATUS_DUPLICATE in issue_kinds:
        result["status"] = STATUS_DUPLICATE
    result["valid"] = result["status"] == STATUS_OK
    return result


# Convenient alias matching the naming used by other objc-list decoders.
decode_property_attributes = parse_property_attributes


def main(argv=None):
    """Decode attribute strings from arguments or JSON lines on stdin."""
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("attributes", nargs="*",
                        help="attribute strings; stdin JSONL if omitted")
    args = parser.parse_args(argv)
    if args.attributes:
        for text in args.attributes:
            print(json.dumps(parse_property_attributes(text), indent=2,
                             ensure_ascii=True))
        return 0

    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            item = json.loads(line)
        except json.JSONDecodeError:
            item = line
        if isinstance(item, dict):
            item = item.get("attributes", item.get("raw"))
        print(json.dumps(parse_property_attributes(item), indent=2,
                         ensure_ascii=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
