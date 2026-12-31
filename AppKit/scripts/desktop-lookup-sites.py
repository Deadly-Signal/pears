#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Conservative call-site inventory for Finder/Dock dynamic Objective-C lookups."""

import re
import subprocess
import sys

APIS = (
    "NSClassFromString",
    "NSProtocolFromString",
    "NSSelectorFromString",
    "sel_registerName",
    "objc_getClass",
    "objc_lookUpClass",
    "objc_getMetaClass",
)


def call_sites(text):
    """Return (address, API) for Rizin `axt` call references."""
    found = set()
    for line in text.splitlines():
        match = re.search(r"\b(0x[0-9a-fA-F]+)\s+\[CALL\].*?\b(" +
                          "|".join(map(re.escape, APIS)) + r")\b", line)
        if match:
            found.add((match.group(1), match.group(2)))
    return sorted(found, key=lambda item: (int(item[0], 16), item[1]))


def main():
    app, binary = sys.argv[1:3]
    commands = ["aaa"]
    commands.extend(f"axt @ sym.imp.{api}" for api in APIS)
    xrefs = subprocess.run(
        ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
         "-c", ";".join(commands), binary],
        check=True, text=True, stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    ).stdout
    for address, api in call_sites(xrefs):
        context = subprocess.run(
            ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
             "-c", f"pd 8 @ {address}-0x20", binary],
            check=True, text=True, stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        ).stdout
        # Rizin labels CFString references, but the referenced object needs
        # pointer-chain decoding to prove its backing cstring. Never guess.
        refs = re.findall(r"reloc\.__CFConstantStringClassReference\.([0-9a-fA-F]+)",
                          context)
        if refs:
            for ref in sorted(set(refs)):
                yield (f"{app}\tcall-site-unresolved\t{api}\t"
                       f"site={address}; CFString-object=0x{ref}; "
                       "confidence=medium (argument object seen; backing literal not decoded); "
                       "AppKit-classification=unknown")
        else:
            yield (f"{app}\tcall-site-unresolved\t{api}\t"
                   f"site={address}; no static argument literal established; "
                   "confidence=low; AppKit-classification=unknown")


if __name__ == "__main__":
    for row in main():
        print(row)
