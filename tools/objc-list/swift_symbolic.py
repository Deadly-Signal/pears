#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Bounded byte scanner for compiler-emitted Swift symbolic mangled names.

See Swift's docs/ABI/Mangling.rst, "Symbolic references". This is not a
demangler or a validation of the referents. Call only on trusted metadata:
the ABI forbids interpreting symbolic references in uncontrolled input.
"""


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
