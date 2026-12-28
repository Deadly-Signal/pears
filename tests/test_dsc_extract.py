#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Host sanity tests for tools/dsc-extract.

These tests require the cached macOS 26 SystemCryptex APFS volume mounted at
temp/mnt (see docs/image-extraction.md). When the cache image is not available
the test is skipped so plain checkouts still pass.
"""

from __future__ import annotations

import argparse
import shutil
import struct
import subprocess
import sys
from pathlib import Path

MH_MAGIC_64 = 0xFEEDFACF
LC_SEGMENT_64 = 0x19
LC_SYMTAB = 0x02
LC_DYSYMTAB = 0x0B
LC_DYLD_INFO = 0x22
LC_DYLD_INFO_ONLY = 0x80000022
LINKEDIT_DATA_CMDS = {
    0x1D,
    0x1E,
    0x26,
    0x29,
    0x2B,
    0x2E,
    0x31,
    0x36,
    0x80000033,
    0x80000034,
}


class MachO:
    """Minimal Mach-O 64 parser for test assertions."""

    def __init__(self, data: bytes):
        self.data = data
        (
            self.magic,
            self.cputype,
            self.cpusubtype,
            self.filetype,
            self.ncmds,
            self.sizeofcmds,
            self.flags,
            _reserved,
        ) = struct.unpack_from("<IIIIIIII", data, 0)
        assert self.magic == MH_MAGIC_64, f"bad Mach-O magic {self.magic:#x}"
        self.segments: dict[str, dict] = {}
        self.commands: list[tuple[int, int, int]] = []
        p = 32
        for _ in range(self.ncmds):
            cmd, cmdsize = struct.unpack_from("<II", data, p)
            self.commands.append((cmd, cmdsize, p))
            if cmd == LC_SEGMENT_64:
                segname = data[p + 8 : p + 24].split(b"\0", 1)[0].decode()
                vmaddr, vmsize, fileoff, filesize = struct.unpack_from(
                    "<QQQQ", data, p + 24
                )
                nsects = struct.unpack_from("<I", data, p + 64)[0]
                self.segments[segname] = {
                    "vmaddr": vmaddr,
                    "vmsize": vmsize,
                    "fileoff": fileoff,
                    "filesize": filesize,
                    "nsects": nsects,
                    "cmd_off": p,
                }
            p += cmdsize
        # Collect all section descriptors.
        self.sections: dict[tuple[str, str], dict] = {}
        for name, seg in self.segments.items():
            q = seg["cmd_off"] + 72
            for _ in range(seg["nsects"]):
                sectname = data[q : q + 16].split(b"\0", 1)[0].decode()
                addr, size, offset = struct.unpack_from("<QQI", data, q + 32)
                self.sections[(name, sectname)] = {
                    "addr": addr,
                    "size": size,
                    "offset": offset,
                }
                q += 80

    def symbols(self) -> list[tuple[str, int, int]]:
        """Return (name, n_type, n_value) for all LC_SYMTAB entries."""
        for cmd, cmdsize, p in self.commands:
            if cmd != LC_SYMTAB:
                continue
            symoff, nsyms, stroff, strsize = struct.unpack_from(
                "<IIII", self.data, p + 8
            )
            out = []
            for i in range(nsyms):
                strx, ntype, _nsect, _ndesc, nvalue = struct.unpack_from(
                    "<IBBHQ", self.data, symoff + i * 16
                )
                assert strx < strsize, f"bad n_strx {strx} >= {strsize}"
                end = self.data.index(0, stroff + strx)
                name = self.data[stroff + strx : end].decode("utf-8", "replace")
                out.append((name, ntype, nvalue))
            return out
        return []


def run(tool: Path, *args: str) -> str:
    proc = subprocess.run(
        [str(tool), *args], capture_output=True, text=True, check=False
    )
    if proc.returncode != 0:
        raise AssertionError(
            f"command failed ({proc.returncode}): {tool} {' '.join(args)}\n"
            f"stdout:\n{proc.stdout}\nstderr:\n{proc.stderr}"
        )
    return proc.stdout


def main() -> int:
    here = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--cache",
        default=str(
            here
            / "temp/mnt/root/System/Library/dyld/dyld_shared_cache_x86_64h"
        ),
    )
    ap.add_argument(
        "--tool", default=str(here / "tools/dsc-extract/build/dsc_extract")
    )
    ap.add_argument("--work", default=str(here / "temp/test-dsc-extract"))
    args = ap.parse_args()

    cache = Path(args.cache)
    tool = Path(args.tool)
    if not cache.exists():
        print(f"SKIP: cache image not available at {cache}")
        return 0
    if not tool.exists():
        print(f"FAIL: extractor not built at {tool}; run tools/dsc-extract/build.sh")
        return 1

    work = Path(args.work)
    work.mkdir(parents=True, exist_ok=True)

    # 1. list finds the AppKit image.
    listing = run(tool, "list", str(cache), "AppKit.framework/Versions/C/AppKit")
    assert "0x00007ff806d8d000" in listing, listing
    assert "/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit" in listing

    # 2. extract AppKit and sanity check the standalone Mach-O.
    appkit_path = work / "AppKit"
    run(
        tool,
        "extract",
        str(cache),
        "/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit",
        str(appkit_path),
    )
    data = appkit_path.read_bytes()
    mo = MachO(data)
    assert mo.cputype == 0x01000007, f"unexpected cputype {mo.cputype:#x}"
    expected_segments = [
        "__TEXT",
        "__DATA_CONST",
        "__DATA",
        "__DATA_DIRTY",
        "__LINKEDIT",
    ]
    for seg in expected_segments:
        assert seg in mo.segments, f"missing segment {seg}"
    total_sections = sum(s["nsects"] for s in mo.segments.values())
    assert total_sections == 60, f"expected 60 sections, got {total_sections}"
    assert mo.segments["__TEXT"]["fileoff"] == 0
    assert mo.segments["__TEXT"]["vmaddr"] == 0x7FF806D8D000

    # Every load command offset must point inside the output file.
    for cmd, cmdsize, p in mo.commands:
        if cmd in LINKEDIT_DATA_CMDS:
            off, size = struct.unpack_from("<II", data, p + 8)
            if cmd == 0x31:  # LC_NOTE uses 64-bit offset/size
                off, size = struct.unpack_from("<QQ", data, p + 24)
            assert off == 0 or off + size <= len(data), (
                f"cmd {cmd:#x} slice {off:#x}+{size:#x} outside file"
            )
        elif cmd == LC_SYMTAB:
            symoff, nsyms, stroff, strsize = struct.unpack_from(
                "<IIII", data, p + 8
            )
            assert symoff + nsyms * 16 <= len(data)
            assert stroff + strsize <= len(data)
        elif cmd == LC_DYSYMTAB:
            fields = struct.unpack_from("<18I", data, p + 8)
            # (offset field index, count field index, element size)
            for oi, ci, esz in [
                (6, 7, 8),
                (8, 9, 56),
                (10, 11, 4),
                (12, 13, 4),
                (14, 15, 8),
                (16, 17, 8),
            ]:
                off, cnt = fields[oi], fields[ci]
                assert cnt == 0 or off + cnt * esz <= len(data)
        elif cmd in (LC_DYLD_INFO, LC_DYLD_INFO_ONLY):
            for k in range(5):
                off, size = struct.unpack_from("<II", data, p + 8 + k * 8)
                assert size == 0 or off + size <= len(data)

    syms = mo.symbols()
    assert len(syms) == 148608, f"expected 148608 symbols, got {len(syms)}"
    names = {s[0] for s in syms}
    assert "+[NSApplication sharedApplication]" in names
    assert "-[NSWindow makeKeyAndOrderFront:]" in names or any(
        n.startswith("-[NSWindow ") for n in names
    )

    # Rebased __got pointers: check first pointer is a plain unslid cache
    # vmaddr (not a slide-info chain value with delta bits).
    got = mo.sections[("__DATA_CONST", "__got")]
    first_ptr = struct.unpack_from("<Q", data, got["offset"])[0]
    assert 0x7FF800000000 <= first_ptr < 0x7FF880000000, hex(first_ptr)
    assert first_ptr & 7 == 0, hex(first_ptr)

    # 3. Extract a small image that lives in a subcache (.02).
    sub_path = work / "libswiftAppKit.dylib"
    run(
        tool,
        "extract",
        str(cache),
        "/usr/lib/swift/libswiftAppKit.dylib",
        str(sub_path),
    )
    sub_mo = MachO(sub_path.read_bytes())
    sub_syms = sub_mo.symbols()
    assert len(sub_syms) == 2, sub_syms
    assert any(s[0] == "_AppKitVersionNumber" for s in sub_syms)

    print(f"PASS: dsc_extract tests ({len(syms)} AppKit symbols, "
          f"{total_sections} sections)")
    shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
