#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Bounded byte scanner for compiler-emitted Swift symbolic mangled names.

See Swift's docs/ABI/Mangling.rst, "Symbolic references". This is not a
general-purpose demangler or a validation of the referents. Call only on trusted metadata:
the ABI forbids interpreting symbolic references in uncontrolled input.
"""

import re


# Only plain length-prefixed ASCII identifiers; exclude word substitutions,
# punycode and noncanonical lengths. Context scans cap input at 4096 bytes.
_IDENTIFIER = re.compile(r"([1-9][0-9]{0,3})([A-Za-z_][A-Za-z_0-9]*)")


def _take_identifier(text):
    match = _IDENTIFIER.match(text)
    if not match:
        raise ValueError("expected plain Swift identifier")
    start = match.start(2)
    end = start + int(match[1])
    if end > match.end():
        raise ValueError("short Swift identifier")
    return text[start:end], text[end:]


def textual_class_context(context):
    """Extract naming evidence from two complete Tahoe textual class forms."""
    kind = context["kind"]
    field = {"extension": "extended_context", "anonymous": "mangled_context_name"}.get(kind)
    name = context.get(field) or {}
    text = name.get("mangled_text")
    if (name.get("status") != "terminated"
            or name.get("has_symbolic_references") is not False or not text):
        return None
    evidence = {"context_descriptor": context["address"], "mangled_name": text}
    try:
        if kind == "extension" and text.startswith("So"):
            class_name, tail = _take_identifier(text[2:])
            if tail == "C":
                return dict(evidence, kind="objc_imported_class", class_name=class_name)
        if kind == "anonymous" and text.startswith("$s"):
            module, tail = _take_identifier(text[2:])
            class_name, tail = _take_identifier(tail)
            discriminator, tail = _take_identifier(tail)
            if tail == "LLC" and re.fullmatch(r"_[0-9A-F]{32}", discriminator):
                return dict(evidence, kind="swift_private_class", module=module,
                            class_name=class_name, private_discriminator=discriminator)
    except ValueError:
        pass
    return None


def scan_symbolic_name(cache, address, max_bytes, pointer_size=8):
    """Read at most max_bytes, preserving binary payloads and partial results.

    Addresses are unslid VM addresses. Relative displacements are signed and
    based at the first payload byte, not the marker. Indirect references expose
    the slot address only; neither slots nor referents are dereferenced.
    A result's raw bytes exclude the terminator, and include incomplete payloads.
    """
    if address < 0 or address >= 1 << 64 or max_bytes < 0:
        raise ValueError("invalid scan range")
    if max_bytes > (1 << 64) - address:
        raise ValueError("scan range exceeds address space")
    if pointer_size not in (4, 8):
        raise ValueError("pointer size must be 4 or 8")

    raw = bytearray()
    references = []
    status = "limit"
    while len(raw) < max_bytes:
        try:
            value = bytes(cache.read(address + len(raw), 1))
            if len(value) != 1:
                raise ValueError("short read")
        except (ValueError, OSError, OverflowError):
            status = "unmapped"
            break
        marker = value[0]
        if not marker:
            status = "terminated"
            break
        offset = len(raw)
        raw.extend(value)
        if not 1 <= marker <= 0x1f:
            continue
        size = 4 if marker <= 0x17 else pointer_size
        reference = {
            "marker": marker, "marker_address": hex(address + offset),
            "payload_address": hex(address + offset + 1),
            "payload_size": size, "payload": b"", "address": None,
            "status": "truncated",
        }
        references.append(reference)
        # Read incrementally: the range or a mapping can end inside a payload.
        payload = bytearray()
        while len(payload) < size and len(raw) < max_bytes:
            try:
                part = bytes(cache.read(address + len(raw), 1))
                if len(part) != 1:
                    raise ValueError("short read")
            except (ValueError, OSError, OverflowError):
                status = "unmapped"
                break
            payload.extend(part)
            raw.extend(part)
        reference["payload"] = bytes(payload)
        if len(payload) != size:
            if status != "unmapped":
                status = "truncated"
            break
        if marker <= 0x17:
            displacement = int.from_bytes(payload, "little", signed=True)
            target = address + offset + 1 + displacement
            reference["displacement"] = displacement
            if not 0 <= target < 1 << 64:
                reference["status"] = "invalid_address"
            elif marker in (1, 2):
                reference["status"] = "slot_address_computed" if marker == 2 else "address_computed"
                reference["address"] = hex(target)
            else:
                # The encoding is known even where the marker's meaning is not.
                reference["status"] = "relative_address_computed"
                reference["address"] = hex(target)
        else:
            # Absolute kinds are reserved by the ABI; retain bits without
            # assuming fixups, authentication, or dereference semantics.
            reference["status"] = "absolute_payload_uninterpreted"
    return {"address": hex(address), "raw": bytes(raw),
            "references": references, "status": status}


def validate_context_references(cache, result):
    """Check direct/indirect context reference headers; do not execute metadata.

    Only the ABI's marker 1/2 context references are checked. A successful
    header check is not a full descriptor validation or a demangled name.
    """
    kinds = {0: "module", 1: "extension", 2: "anonymous", 3: "protocol",
             4: "opaque", 16: "class", 17: "struct", 18: "enum"}
    for reference in result["references"]:
        if reference["marker"] not in (1, 2) or not reference["address"]:
            continue
        address = int(reference["address"], 16)
        validation = {}
        reference["validation"] = validation
        try:
            if reference["marker"] == 2:
                address = cache.pointer(address)
                if not address:
                    validation["status"] = "null_indirect_pointer"
                    continue
            validation["descriptor_address"] = hex(address)
            flags, _ = cache.unpack("<Ii", address)
        except (ValueError, OSError, OverflowError):
            validation["status"] = "unmapped_reference"
            continue
        kind = flags & 0x1f
        validation["flags"] = hex(flags)
        if flags & 0xff00:
            validation["status"] = "unknown_descriptor_version"
        elif kind not in kinds:
            validation["status"] = "unknown_context_kind"
        else:
            validation["status"] = "validated_context_header"
            validation["kind"] = kinds[kind]
    return result
