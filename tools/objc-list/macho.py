#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Bounded reader for file-backed segments and sections of a 64-bit Mach-O."""

import struct


class MachO:
    """Read unslid virtual addresses from a standalone, rebased Mach-O."""

    def __init__(self, data):
        self.data = data
        self.segments = []
        self.sections = {}
        if len(data) < 32 or struct.unpack_from("<I", data)[0] != 0xfeedfacf:
            raise ValueError("expected a little-endian 64-bit Mach-O")
        commands, command_bytes = struct.unpack_from("<II", data, 16)
        end = 32 + command_bytes
        if end > len(data):
            raise ValueError("truncated load commands")
        offset = 32
        for _ in range(commands):
            if offset + 8 > end:
                raise ValueError("truncated load command")
            cmd, size = struct.unpack_from("<II", data, offset)
            if size < 8 or offset + size > end:
                raise ValueError("invalid load command size")
            if cmd == 0x19:
                if size < 72:
                    raise ValueError("truncated segment")
                vm, _, fileoff, filesize = struct.unpack_from("<QQQQ", data, offset + 24)
                count = struct.unpack_from("<I", data, offset + 64)[0]
                if count > (size - 72) // 80 or fileoff + filesize > len(data):
                    raise ValueError("invalid segment or sections")
                self.segments.append((vm, filesize, fileoff))
                for index in range(count):
                    section = offset + 72 + 80 * index
                    name = data[section:section + 16].split(b"\0")[0].decode("ascii")
                    segment = data[section + 16:section + 32].split(b"\0")[0].decode("ascii")
                    address, length = struct.unpack_from("<QQ", data, section + 32)
                    key = (segment, name)
                    if key in self.sections:
                        raise ValueError("duplicate section")
                    self.sections[key] = (address, length)
            offset += size

    def read(self, address, size):
        if size < 0:
            raise ValueError("negative read size")
        for vm, length, offset in self.segments:
            if vm <= address and address - vm <= length and size <= length - (address - vm):
                start = offset + address - vm
                return self.data[start:start + size]
        raise ValueError(f"unmapped image address {address:#x} size {size:#x}")

    def unpack(self, fmt, address):
        return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))

    def string(self, address):
        if not address:
            return None
        for vm, length, offset in self.segments:
            if vm <= address < vm + length:
                start = offset + address - vm
                end = self.data.find(b"\0", start, offset + length)
                if end < 0:
                    raise ValueError(f"unterminated string at {address:#x}")
                return self.data[start:end].decode("utf-8", errors="surrogateescape")
        raise ValueError(f"unmapped string at {address:#x}")
