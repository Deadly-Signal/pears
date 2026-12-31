#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Conservative call-site and CFString literal inventory for Finder/Dock."""

import pathlib
import re
import struct
import subprocess
import sys

APIS = (
    "NSClassFromString", "NSProtocolFromString", "NSSelectorFromString",
    "sel_registerName", "objc_getClass", "objc_lookUpClass", "objc_getMetaClass",
)
MAX_LITERAL = 1 << 20


def call_sites(text):
    """Return (address, API) for Rizin `axt` call references."""
    found = set()
    api_re = "|".join(map(re.escape, APIS))
    for line in text.splitlines():
        match = re.search(r"\b(0x[0-9a-fA-F]+)\s+\[CALL\].*?\b(" +
                          api_re + r")\b", line)
        if match:
            found.add((match.group(1), match.group(2)))
    return sorted(found, key=lambda item: (int(item[0], 16), item[1]))


def macho_segments(data):
    """Read bounded 64-bit Mach-O segment mappings (vmaddr/filesize)."""
    if len(data) < 32 or data[:4] != b"\xcf\xfa\xed\xfe":
        raise ValueError("expected little-endian 64-bit Mach-O")
    _, _, _, _, ncmds, sizeofcmds, _, _ = struct.unpack_from("<IiiIIIII", data)
    end = 32 + sizeofcmds
    if end > len(data):
        raise ValueError("load commands exceed file bounds")
    segments = []
    pos = 32
    for _ in range(ncmds):
        if pos + 8 > end:
            raise ValueError("truncated load command")
        cmd, cmdsize = struct.unpack_from("<II", data, pos)
        if cmdsize < 8 or pos + cmdsize > end:
            raise ValueError("invalid load command size")
        if cmd == 0x19:  # LC_SEGMENT_64
            if cmdsize < 72:
                raise ValueError("truncated LC_SEGMENT_64")
            vmaddr, _, fileoff, filesize = struct.unpack_from("<QQQQ", data, pos + 24)
            if fileoff <= len(data) and filesize <= len(data) - fileoff:
                segments.append((vmaddr, vmaddr + filesize, fileoff))
        pos += cmdsize
    return segments


def mapped_offset(segments, address, size):
    for start, end, fileoff in segments:
        if start <= address and size <= end - address:
            return fileoff + address - start
    return None


def decode_cfstring(data, segments, address):
    """Decode 64-bit CFString/NSConstantString {isa, flags, ptr, length}."""
    offset = mapped_offset(segments, address, 32)
    if offset is None or offset + 32 > len(data):
        return None
    _, flags, chars, length = struct.unpack_from("<QQQQ", data, offset)
    # Mach-O chained-fixup encodings can leave high tag bits in a raw pointer;
    # these x86_64 user-space objects use the canonical low 48-bit address.
    chars &= 0x0000FFFFFFFFFFFF
    if length > MAX_LITERAL:
        return None
    # CFString's 0x10 bit marks inline UTF-16 storage in this ABI.
    if flags & 0x10:
        byte_count = length * 2
        char_offset = mapped_offset(segments, chars, byte_count)
        if char_offset is None or char_offset + byte_count > len(data):
            return None
        try:
            return data[char_offset:char_offset + byte_count].decode("utf-16le")
        except UnicodeDecodeError:
            return None
    char_offset = mapped_offset(segments, chars, length)
    if char_offset is None or char_offset + length > len(data):
        return None
    raw = data[char_offset:char_offset + length]
    if b"\0" in raw:
        return None
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return None


def class_inventory(appkit):
    """Return exported and header-declared class names for staged AppKit."""
    exports = set()
    output = subprocess.run(
        ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
         "-c", "is", str(appkit)], check=True, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    ).stdout
    for line in output.splitlines():
        match = re.search(r"(?:class )?(_?NS[A-Za-z0-9_]+)\s*$", line)
        if match:
            exports.add(match.group(1))
        match = re.search(r"_OBJC_CLASS_\$_(_?NS[A-Za-z0-9_]+)\b", line)
        if match:
            exports.add(match.group(1))
    declared = set()
    headers = appkit.parent / "Headers"
    if headers.is_dir():
        for header in sorted(headers.glob("*.h")):
            try:
                text = header.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
                declared.update(re.findall(r"@interface\s+(_?NS[A-Za-z0-9_]+)", text))
    return exports, declared


def classify(name, inventories):
    exports, declared = inventories
    if name in exports:
        return "exported"
    if name in declared:
        return "declared"
    return "unknown"


def main():
    app, binary, appkit = sys.argv[1:4]
    commands = ["aaa"]
    commands.extend(f"axt @ sym.imp.{api}" for api in APIS)
    xrefs = subprocess.run(
        ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
         "-c", ";".join(commands), binary],
        check=True, text=True, stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    ).stdout
    data = pathlib.Path(binary).read_bytes()
    segments = macho_segments(data)
    inventories = class_inventory(pathlib.Path(appkit))
    for address, api in call_sites(xrefs):
        context = subprocess.run(
            ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
             "-c", f"pd 8 @ {address}-0x20", binary],
            check=True, text=True, stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        ).stdout
        refs = sorted(set(re.findall(
            r"reloc\.__CFConstantStringClassReference\.([0-9a-fA-F]+)", context
        )))
        resolved = []
        for ref in refs:
            obj = int(ref, 16)
            name = decode_cfstring(data, segments, obj)
            if name is not None:
                resolved.append((obj, name))
        if resolved:
            for obj, name in resolved:
                # TSV's original four-column schema is kept; extra evidence is
                # carried in detail so existing consumers remain compatible.
                yield (f"{app}\tcall-site-resolved\t{api}\t"
                       f"site={address}; CFString-object=0x{obj:x}; "
                       f"resolved-name={name}; AppKit-classification="
                       f"{classify(name, inventories)}; confidence=medium "
                       "(nearby object; register dataflow not fully proven)")
        elif refs:
            for ref in refs:
                yield (f"{app}\tcall-site-unresolved\t{api}\t"
                       f"site={address}; CFString-object=0x{int(ref, 16):x}; "
                       "CFString-decode=out-of-bounds-or-unsupported; "
                       "AppKit-classification=unknown")
        else:
            yield (f"{app}\tcall-site-unresolved\t{api}\t"
                   f"site={address}; no static argument literal established; "
                   "confidence=low; AppKit-classification=unknown")


if __name__ == "__main__":
    for row in main():
        print(row)
