#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Read supported Swift context chains without executing metadata.

Layouts follow Swift's ABI headers (``Metadata.h``, ``MetadataValues.h`` and
``GenericContext.h``):

* Every context descriptor begins with a little-endian ``uint32_t`` flags
  word and a signed 32-bit indirectable relative parent pointer.
* Kinds 0 (module), 1 (extension), 2 (anonymous), 16 (class), 17 (struct)
  and 18 (enum) are decoded here.  Kinds 3 (protocol), 4 (opaque type) and
  other type kinds remain unsupported and raise ``ValueError``.
* Modules have a relative direct name pointer at offset 8, must not be
  generic, and have a null parent.
* Nominal types have a relative direct name pointer at offset 8 and a
  non-null parent.
* Extensions have a relative direct pointer to the extended type's mangled
  ``Self`` name at offset 8; their parent is the declaring module context, not
  the extended type.  Generic extensions append a generic context header at
  offset 12.
* Anonymous contexts have no name field at offset 8.  Their trailing objects
  are an optional generic context header at offset 8 (eight bytes: four
  ``uint16_t`` fields), generic parameter bytes, aligned 12-byte requirement
  records, optional pack/conditional/value sections, and finally, only when
  bit 0 of the kind-specific flags is set, a relative direct pointer to the
  mangled context name (aligned to four bytes).

Flags bits 8-15 are reserved by current Swift headers (historically the
version mask) and must be zero.  Kind-specific flags live in bits 16-31.
Mangled names are reported as raw bytes/text only; they are never demangled,
resolved to runtime names, or instantiated into concrete types.
"""

import struct

NOMINAL_KINDS = {0: "module", 16: "class", 17: "struct", 18: "enum"}
SUPPORTED_KINDS = {**NOMINAL_KINDS, 1: "extension", 2: "anonymous"}
KIND_MASK = 0x1f
RESERVED_FLAGS_MASK = 0xff00  # current Swift reserves bits 8-15
HAS_INVERTIBLE_PROTOCOLS = 0x20
UNIQUE_FLAG = 0x40
GENERIC_FLAG = 0x80
KIND_SPECIFIC_SHIFT = 16
MAX_TRAILING_BYTES = 16 * 1024 * 1024
MAX_MANGLED_NAME_BYTES = 4096


def _in_range(address, size=0):
    return (isinstance(address, int) and 0 <= address < 1 << 64 and
            0 <= size <= (1 << 64) - address)


def _unpack(cache, fmt, address, label):
    size = struct.calcsize(fmt)
    if not _in_range(address, size):
        raise ValueError(f"invalid Swift {label} address")
    try:
        return cache.unpack(fmt, address)
    except (ValueError, OSError, OverflowError, struct.error) as error:
        raise ValueError(f"unmapped Swift {label}") from error


def _bytes(cache, address, size, label):
    if size == 0:
        return b""
    if not _in_range(address, size):
        raise ValueError(f"invalid Swift {label} range")
    if size > MAX_TRAILING_BYTES:
        raise ValueError(f"oversized Swift {label}")
    try:
        return cache.unpack(f"<{size}s", address)[0]
    except (ValueError, OSError, OverflowError, struct.error) as error:
        raise ValueError(f"unmapped Swift {label}") from error


def _pointer(cache, address, label):
    if not _in_range(address, 8):
        raise ValueError(f"invalid Swift {label} address")
    try:
        return cache.pointer(address)
    except (ValueError, OSError, OverflowError, struct.error) as error:
        raise ValueError(f"unmapped Swift {label}") from error


def _align(address, base, alignment):
    """Align a trailing address relative to its descriptor base address."""
    offset = address - base
    return base + ((offset + alignment - 1) & ~(alignment - 1))


def _relative_string(cache, field, relative, label, missing_error, empty_error):
    if not relative:
        raise ValueError(missing_error)
    target = field + relative
    if not _in_range(target) or target == 0:
        raise ValueError(f"invalid Swift {label} name address")
    try:
        value = cache.string(target)
    except (ValueError, OSError, OverflowError) as error:
        raise ValueError(f"unmapped Swift {label} name") from error
    if not value:
        raise ValueError(empty_error)
    return value


def _mangled_name(cache, address, label):
    """Read a possibly symbolic null-terminated mangled name without demangling.

    Symbolic references use markers 1..0x17 with four payload bytes and
    0x18..0x1f with eight payload bytes on 64-bit targets; payload may include
    null bytes, so scanning must skip the payload rather than stopping at it.
    """
    if not _in_range(address):
        raise ValueError(f"invalid Swift {label} mangled name address")
    raw = bytearray()
    references = 0
    cursor = address
    while True:
        if len(raw) >= MAX_MANGLED_NAME_BYTES:
            raise ValueError(f"Swift {label} mangled name too long")
        byte = _unpack(cache, "<B", cursor, f"{label} mangled name")[0]
        if byte == 0:
            break
        raw.append(byte)
        cursor += 1
        if 1 <= byte <= 0x17:
            payload_size = 4
        elif 0x18 <= byte <= 0x1f:
            payload_size = 8
        else:
            continue
        if len(raw) + payload_size > MAX_MANGLED_NAME_BYTES:
            raise ValueError(f"Swift {label} mangled name too long")
        raw.extend(_bytes(cache, cursor, payload_size, f"{label} mangled name"))
        cursor += payload_size
        references += 1
    if not raw:
        raise ValueError(f"empty Swift {label} mangled name")
    text = None
    if not references:
        try:
            text = bytes(raw).decode("utf-8")
        except UnicodeDecodeError:
            text = None
    return {
        "address": hex(address),
        "raw_hex": bytes(raw).hex(),
        "mangled_text": text,
        "has_symbolic_references": bool(references),
        "status": "terminated",
    }


def _generic_trailing(cache, base, header, label):
    """Validate and measure a non-type generic trailing-context layout.

    Extension and anonymous descriptors use ``GenericContextDescriptorHeader``
    directly (8 bytes), not the 16-byte ``TypeGenericContextDescriptorHeader``
    used by nominal type descriptors.  Returns the header summary and the
    address immediately after all generic trailing objects.
    """
    params, requirements, key_args, header_flags = _unpack(
        cache, "<HHHH", header, f"{label} generic header")
    if header_flags & ~0x7:
        raise ValueError(f"unsupported Swift {label} generic flags")
    info = {
        "address": hex(header),
        "parameter_count": params,
        "requirement_count": requirements,
        "key_argument_count": key_args,
        "flags": hex(header_flags),
    }
    cursor = header + 8
    _bytes(cache, cursor, params, f"{label} generic parameters")
    cursor += params
    cursor = _align(cursor, base, 4)
    _bytes(cache, cursor, requirements * 12,
           f"{label} generic requirements")
    cursor += requirements * 12
    if header_flags & 0x1:
        num_packs, _ = _unpack(cache, "<HH", cursor,
                               f"{label} generic pack header")
        cursor += 4
        _bytes(cache, cursor, num_packs * 8,
               f"{label} generic pack descriptors")
        cursor += num_packs * 8
    if header_flags & 0x2:
        bitset, = _unpack(cache, "<H", cursor,
                          f"{label} conditional inverted protocols")
        cursor += 2
        count = bitset.bit_count()
        raw_counts = _bytes(cache, cursor, count * 2,
                            f"{label} conditional counts")
        counts = (list(struct.unpack(f"<{count}H", raw_counts))
                  if count else [])
        if any(first > second for first, second in zip(counts, counts[1:])):
            raise ValueError("decreasing Swift conditional requirement counts")
        cursor += count * 2
        cursor = _align(cursor, base, 4)
        total = counts[-1] if counts else 0
        _bytes(cache, cursor, total * 12,
               f"{label} conditional requirements")
        cursor += total * 12
    if header_flags & 0x4:
        values, = _unpack(cache, "<I", cursor, f"{label} generic values header")
        cursor += 4
        _bytes(cache, cursor, values * 4, f"{label} generic values")
        cursor += values * 4
    info["trailing_end"] = hex(cursor)
    return info, cursor


def _resolve_parent(cache, descriptor, raw, missing_error):
    if not raw:
        raise ValueError(missing_error)
    field = descriptor + 4
    offset = raw & ~1
    location = field + offset
    if not _in_range(location):
        raise ValueError("invalid Swift context parent address")
    if raw & 1:
        parent = _pointer(cache, location, "indirect context parent slot")
        if not parent:
            raise ValueError("null indirect Swift context parent")
        return parent, location, True
    if not location or location >= 1 << 64:
        raise ValueError("invalid Swift context parent address")
    return location, location, False


def _decode_chain(cache, address, nominal_only=False):
    if not address:
        raise ValueError("missing Swift context")
    seen = set()
    reverse_parts = []
    current = address
    while current:
        if current in seen:
            raise ValueError("cyclic Swift context parent")
        seen.add(current)
        flags, parent_raw = _unpack(cache, "<Ii", current, "context descriptor")
        if flags & RESERVED_FLAGS_MASK:
            raise ValueError("unsupported Swift context version/reserved flags")
        kind_raw = flags & KIND_MASK
        if kind_raw not in SUPPORTED_KINDS:
            raise ValueError("unsupported Swift context kind")
        if nominal_only and kind_raw not in NOMINAL_KINDS:
            raise ValueError("unsupported Swift context kind or flags")
        kind = SUPPORTED_KINDS[kind_raw]
        generic = bool(flags & GENERIC_FLAG)
        kind_flags = (flags >> KIND_SPECIFIC_SHIFT) & 0xffff
        part = {
            "address": hex(current),
            "kind": kind,
            "name": None,
            "generic": generic,
            "flags": hex(flags),
            "unique": bool(flags & UNIQUE_FLAG),
            "parent_address": None,
            "parent_indirect": False,
        }
        if kind == "module":
            if (parent_raw or generic or kind_flags or
                    flags & HAS_INVERTIBLE_PROTOCOLS):
                raise ValueError("invalid Swift module context")
            name_rel, = _unpack(cache, "<i", current + 8,
                                "module context name pointer")
            part["name"] = _relative_string(
                cache, current + 8, name_rel, "module",
                "missing Swift context name", "empty Swift context name")
            reverse_parts.append(part)
            break
        if kind in ("class", "struct", "enum"):
            if flags & HAS_INVERTIBLE_PROTOCOLS:
                # Allowed by the ABI; the invertible-protocol trailing set is
                # not needed for the parent/name chain and is not decoded here.
                pass
            name_rel, = _unpack(cache, "<i", current + 8,
                                "type context name pointer")
            part["name"] = _relative_string(
                cache, current + 8, name_rel, "context",
                "missing Swift context name", "empty Swift context name")
            parent, _, indirect = _resolve_parent(
                cache, current, parent_raw, "Swift type missing parent")
            part["parent_address"] = hex(parent)
            part["parent_indirect"] = indirect
            reverse_parts.append(part)
            current = parent
            continue
        if kind == "extension":
            if kind_flags or flags & HAS_INVERTIBLE_PROTOCOLS:
                raise ValueError("unsupported Swift extension flags")
            extended_rel, = _unpack(cache, "<i", current + 8,
                                    "extension extended context pointer")
            if not extended_rel:
                raise ValueError("missing Swift extension extended context")
            extended_address = current + 8 + extended_rel
            part["extended_context"] = _mangled_name(
                cache, extended_address, "extension extended context")
            parent, _, indirect = _resolve_parent(
                cache, current, parent_raw, "Swift extension missing parent")
            part["parent_address"] = hex(parent)
            part["parent_indirect"] = indirect
            part["generic_header"] = None
            if generic:
                header, _ = _generic_trailing(
                    cache, current, current + 12, "extension")
                part["generic_header"] = header
            reverse_parts.append(part)
            current = parent
            continue
        # Anonymous context.
        if kind_flags & ~0x1:
            raise ValueError("unsupported Swift anonymous context flags")
        if flags & HAS_INVERTIBLE_PROTOCOLS:
            raise ValueError("unsupported Swift anonymous context flags")
        has_mangled_name = bool(kind_flags & 0x1)
        part["has_mangled_name"] = has_mangled_name
        part["mangled_context_name"] = None
        part["generic_header"] = None
        cursor = current + 8
        if generic:
            header, cursor = _generic_trailing(
                cache, current, cursor, "anonymous context")
            part["generic_header"] = header
        if has_mangled_name:
            name_field = _align(cursor, current, 4)
            name_rel, = _unpack(cache, "<i", name_field,
                                "anonymous mangled name pointer")
            if not name_rel:
                raise ValueError("missing Swift anonymous mangled context name")
            part["mangled_context_name"] = _mangled_name(
                cache, name_field + name_rel, "anonymous context")
        parent, _, indirect = _resolve_parent(
            cache, current, parent_raw,
            "Swift anonymous context missing parent")
        part["parent_address"] = hex(parent)
        part["parent_indirect"] = indirect
        reverse_parts.append(part)
        current = parent
    parts = list(reversed(reverse_parts))
    if not parts or parts[0]["kind"] != "module":
        raise ValueError("Swift context chain missing module")
    for index, part in enumerate(parts):
        if part["kind"] == "extension":
            if index == 0 or parts[index - 1]["kind"] != "module":
                raise ValueError("Swift extension parent must be module")
    nominal = all(part["kind"] in NOMINAL_KINDS.values() for part in parts)
    return {
        "address": hex(address),
        "kind": parts[-1]["kind"],
        "nominal": nominal,
        "qualified_name": (".".join(part["name"] for part in parts)
                           if nominal else None),
        "generic_context": any(part["generic"] for part in parts),
        "contexts": parts,
    }


def context_chain(cache, address):
    """Decode a module/nominal/extension/anonymous Swift context chain.

    Returns a dictionary with the leaf ``kind``, whether the entire chain is
    ``nominal``, a module-qualified source ``qualified_name`` only for fully
    nominal chains (otherwise ``None``), ``generic_context``, and root-to-leaf
    ``contexts``.  Extensions expose their raw mangled extended context and
    anonymous contexts expose their optional raw mangled context name; neither
    is demangled or resolved to a runtime name or concrete type.
    """
    return _decode_chain(cache, address)


def nominal_context(cache, address):
    """Return module-qualified nominal components, not instantiated types.

    Named module, class, struct and enum contexts are supported; anonymous and
    extension contexts are deliberately rejected rather than misidentified.
    """
    result = _decode_chain(cache, address, nominal_only=True)
    # Preserve the original nominal-only result shape for existing callers.
    return {
        "qualified_name": result["qualified_name"],
        "generic_context": result["generic_context"],
        "contexts": [
            {key: part[key] for key in ("address", "kind", "name", "generic")}
            for part in result["contexts"]
        ],
    }


def extension_context(cache, address):
    """Decode a context chain whose leaf descriptor is an extension."""
    result = _decode_chain(cache, address)
    if result["kind"] != "extension":
        raise ValueError("not a Swift extension context")
    return result


def anonymous_context(cache, address):
    """Decode a context chain whose leaf descriptor is anonymous."""
    result = _decode_chain(cache, address)
    if result["kind"] != "anonymous":
        raise ValueError("not a Swift anonymous context")
    return result
