#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Bounded dyld cache and subcache VM reads with x86-64 v2 pointer fixups."""

import bisect
from functools import lru_cache
import os
import struct


class CacheSet:
    """Open a modern split cache, using its subcache array rather than globbing."""

    def __init__(self, path):
        self.files = []
        self.mappings = []
        self.slides = []
        try:
            main = self._open(path)
            self.main = main
            header = self._read_file(main, 0, 0x228)
            self.header = header
            suboff, subcount = struct.unpack_from("<II", header, 0x188)
            table = self._read_file(main, suboff, subcount * 56)
            for index in range(subcount):
                entry = table[index * 56:(index + 1) * 56]
                suffix = entry[24:56].split(b"\0", 1)[0].decode("ascii")
                if not suffix:
                    suffix = f".{index + 1:02}"
                if not suffix.startswith(".") or "/" in suffix or "\\" in suffix:
                    raise ValueError("invalid subcache suffix")
                sub = self._open(path + suffix)
                if self._read_file(sub, 0x58, 16) != entry[:16]:
                    raise ValueError(f"subcache UUID mismatch: {suffix}")
            self.mappings.sort(key=lambda m: m[0])
            self.starts = [mapping[0] for mapping in self.mappings]
            for first, second in zip(self.mappings, self.mappings[1:]):
                if first[0] + first[1] > second[0]:
                    raise ValueError("overlapping cache mappings")
            optoff, optsize = struct.unpack_from("<QQ", header, 0x1d0)
            if optsize < 56:
                raise ValueError("missing modern Objective-C optimization header")
            opts = self._read_file(main, optoff, min(optsize, 72))
            version = struct.unpack_from("<I", opts)[0]
            if version not in (1, 2):
                raise ValueError(f"unsupported Objective-C optimization version {version}")
            selector_offset = struct.unpack_from("<Q", opts, 48)[0]
            base = struct.unpack_from("<Q", header, 0xe0)[0]
            if not selector_offset or not base:
                raise ValueError("missing shared selector base")
            self.selector_base = base + selector_offset
            self.shared_base = base
            ro_offset = struct.unpack_from("<Q", opts, 8)[0]
            self.header_info_ro = base + ro_offset if ro_offset else None
        except Exception:
            self.close()
            raise

    def close(self):
        for file in self.files:
            file.close()
        self.files.clear()

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()

    @staticmethod
    def _read_file(file, offset, size):
        length = os.fstat(file.fileno()).st_size
        if offset < 0 or size < 0 or offset > length or size > length - offset:
            raise ValueError("cache file range out of bounds")
        data = os.pread(file.fileno(), size, offset)
        if len(data) != size:
            raise ValueError("short cache read")
        return data

    def _open(self, path):
        file = open(path, "rb")
        self.files.append(file)
        header = self._read_file(file, 0, 0x140)
        if not header.startswith(b"dyld_v1"):
            raise ValueError(f"not a dyld cache: {path}")
        off, count = struct.unpack_from("<II", header, 16)
        table = self._read_file(file, off, count * 32)
        length = os.fstat(file.fileno()).st_size
        for index in range(count):
            address, size, fileoff, _, _ = struct.unpack_from("<QQQII", table, index * 32)
            if fileoff > length or size > length - fileoff:
                raise ValueError("cache mapping exceeds file")
            self.mappings.append((address, size, fileoff, file))
        off, count = struct.unpack_from("<II", header, 0x138)
        table = self._read_file(file, off, count * 56)
        for index in range(count):
            vm, size, fileoff, slideoff, slidesize, _, _, _ = struct.unpack_from(
                "<QQQQQQII", table, index * 56)
            if slidesize:
                self.slides.append((vm, size, file, fileoff, slideoff, slidesize))
        return file

    def mapping(self, address):
        index = bisect.bisect_right(self.starts, address) - 1
        if index < 0 or address >= self.mappings[index][0] + self.mappings[index][1]:
            raise ValueError(f"unmapped cache address {address:#x}")
        return self.mappings[index]

    @lru_cache(maxsize=4096)
    def _page(self, start, size, fileoff, file, page):
        offset = page * 4096
        return self._read_file(file, fileoff + offset, min(4096, size - offset))

    def read(self, address, size):
        if address < 0 or size < 0:
            raise ValueError("negative address or size")
        parts = []
        while size:
            vm, length, offset, file = self.mapping(address)
            within = address - vm
            page, index = divmod(within, 4096)
            chunk = self._page(vm, length, offset, file, page)
            amount = min(size, len(chunk) - index)
            if amount <= 0:
                raise ValueError("invalid cache read")
            parts.append(chunk[index:index + amount])
            address += amount
            size -= amount
        return b"".join(parts)

    def unpack(self, fmt, address):
        return struct.unpack(fmt, self.read(address, struct.calcsize(fmt)))

    def string(self, address):
        if not address:
            return None
        chunks = []
        for _ in range(256):
            vm, length, _, _ = self.mapping(address)
            count = min(256, length - (address - vm))
            chunk = self.read(address, count)
            end = chunk.find(b"\0")
            if end >= 0:
                return (b"".join(chunks) + chunk[:end]).decode("utf-8", "surrogateescape")
            chunks.append(chunk)
            address += count
        raise ValueError("cache string exceeds 65536 bytes")

    @lru_cache(maxsize=64)
    def _slide_info(self, file, offset, size):
        return self._read_file(file, offset, size)

    @lru_cache(maxsize=4096)
    def _fixups(self, slide_index, page):
        vm, size, file, fileoff, slideoff, slidesize = self.slides[slide_index]
        info = self._slide_info(file, slideoff, slidesize)
        if len(info) < 40:
            raise ValueError("truncated slide info")
        version, page_size, start_off, start_count, extra_off, extra_count, mask, add = \
            struct.unpack_from("<IIIIIIQQ", info)
        if version != 2 or not page_size or not mask:
            raise ValueError(f"unsupported slide-info version {version}")
        if start_off + start_count * 2 > len(info) or extra_off + extra_count * 2 > len(info):
            raise ValueError("truncated slide-info table")
        if page >= start_count or page * page_size >= size:
            raise ValueError("slide page out of bounds")
        start, = struct.unpack_from("<H", info, start_off + page * 2)
        if start == 0x4000:
            return {}
        starts = []
        if start & 0x8000:
            index = start & 0x3fff
            while True:
                if index >= extra_count:
                    raise ValueError("slide extras out of bounds")
                entry, = struct.unpack_from("<H", info, extra_off + index * 2)
                starts.append((entry & 0x7fff) * 4)
                index += 1
                if entry & 0x8000:
                    break
        else:
            starts.append(start * 4)
        shift = (mask & -mask).bit_length() - 3
        if shift < 0:
            raise ValueError("invalid slide delta mask")
        page_data = self._read_file(file, fileoff + page * page_size, min(page_size, size - page * page_size))
        result = {}
        for offset in starts:
            while True:
                if offset + 8 > len(page_data):
                    raise ValueError("slide chain outside page")
                raw, = struct.unpack_from("<Q", page_data, offset)
                value = raw & ~mask
                result[vm + page * page_size + offset] = value + add if value else 0
                delta = (raw & mask) >> shift
                if not delta:
                    break
                offset += delta
        return result

    def pointer(self, address):
        raw, = self.unpack("<Q", address)
        for index, (vm, size, file, _, offset, slidesize) in enumerate(self.slides):
            if vm <= address and address + 8 <= vm + size:
                info = self._slide_info(file, offset, slidesize)
                if len(info) < 8:
                    raise ValueError("truncated slide info")
                page_size, = struct.unpack_from("<I", info, 4)
                if not page_size:
                    raise ValueError("invalid slide page size")
                return self._fixups(index, (address - vm) // page_size).get(address, raw)
        return raw
