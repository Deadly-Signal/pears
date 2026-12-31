#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare decoded desktop lookup literals with the repository AppKit surface."""

import pathlib
import re
import subprocess
import sys


def exported_classes(binary):
    result = subprocess.run(
        ["rizin", "-q", "-e", "bin.strings=false", "-e", "scr.color=0",
         "-c", "is", str(binary)], check=True, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    )
    classes = set()
    for line in result.stdout.splitlines():
        match = re.search(r"_OBJC_CLASS_\$_(_?NS[A-Za-z0-9_]+)\b", line)
        if match:
            classes.add(match.group(1))
            continue
        # Rizin prints repository-built classes as "class NSFoo" rather than
        # by symbol name; accept that form too.
        match = re.search(r"\bclass\s+(_?NS[A-Za-z0-9_]+)\b", line)
        if match:
            classes.add(match.group(1))
    return classes


def header_inventory(root):
    classes, selectors = set(), set()
    if not root:
        return classes, selectors
    for header in pathlib.Path(root).rglob("*.h"):
        try:
            text = header.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        classes.update(re.findall(r"@interface\s+(_?[A-Za-z][A-Za-z0-9_]*)", text))
        for declaration in re.findall(r"^[+-]\s*\([^)]*\)([^;{]+)", text, re.M):
            selectors.update(re.findall(r"([A-Za-z_]\w*:?)", declaration))
    return classes, selectors


def resolved_names(evidence):
    names = set()
    for line in pathlib.Path(evidence).read_text(encoding="utf-8").splitlines():
        match = re.search(r"(?:^|; )resolved-name=([^;\t]+)", line)
        if match:
            names.add(match.group(1))
    return names


def classify(name, direct, headers, selectors):
    if name in direct:
        return "direct"
    if name in selectors:
        return "direct"
    if name in headers:
        return "reexport"
    return "absent"


def main(argv):
    if len(argv) != 5:
        raise SystemExit("usage: audit-desktop-resolution.py evidence.tsv repo-AppKit include-root output")
    evidence, binary, include_root, output = argv[1:]
    direct = exported_classes(binary)
    header_classes, selectors = header_inventory(include_root)
    names = resolved_names(evidence)
    rows = [(name, classify(name, direct, header_classes, selectors)) for name in sorted(names)]
    missing_classes = sorted(name for name in names
                             if name.startswith(("NS", "_NS")) and
                             classify(name, direct, header_classes, selectors) == "absent")
    missing_selectors = sorted(name for name in names
                               if ":" in name and
                               classify(name, direct, header_classes, selectors) == "absent")
    with pathlib.Path(output).open("w", encoding="utf-8") as stream:
        stream.write("Repository AppKit desktop lookup resolution\n")
        stream.write(f"Resolved distinct names: {len(names)}\n")
        for status in ("direct", "reexport", "absent"):
            stream.write(f"{status}: {sum(value == status for _, value in rows)}\n")
        stream.write("\nName classifications (name\\tstatus):\n")
        for name, status in rows:
            stream.write(f"{name}\t{status}\n")
        stream.write("\nMissing class names:\n")
        stream.writelines(f"{name}\n" for name in missing_classes)
        stream.write("\nMissing selector names:\n")
        stream.writelines(f"{name}\n" for name in missing_selectors)
        stream.write("\nNote: reexport means a matching header declaration without "
                     "a matching class export (a candidate, not proof of a Mach-O "
                     "re-export). Selector direct means declared by an include "
                     "header; this is not runtime availability proof.\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
