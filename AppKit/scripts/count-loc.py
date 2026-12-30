#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Count AppKit source lines of code (.c/.h/.m), excluding tests.

The README progress table records the total AppKit source lines across
.c, .h, and .m files, excluding all test files and build output. This
script is the single source of truth for that number.

Usage:
    python3 AppKit/scripts/count-loc.py                 # print total
    python3 AppKit/scripts/count-loc.py --per-component # grouped counts
"""
from __future__ import annotations

import argparse
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
COUNTED_EXTENSIONS = {".c", ".h", ".m"}

# Directory names that are never counted as framework source.
EXCLUDED_DIRS = {"tests", "build", "temp", "third_party"}


def count_file(path: pathlib.Path) -> int:
    """Return the number of source lines in a text file."""
    with path.open("rb") as handle:
        return sum(1 for _ in handle)


def iter_source_files(root: pathlib.Path):
    """Yield every counted source file below `root`."""
    for path in root.rglob("*"):
        if not path.is_file() or path.suffix not in COUNTED_EXTENSIONS:
            continue
        if EXCLUDED_DIRS & set(path.relative_to(root).parts):
            continue
        yield path


def grouped_counts(root: pathlib.Path) -> dict[str, int]:
    """Return LoC grouped by first directory level below `root`."""
    groups: dict[str, int] = {}
    for path in iter_source_files(root):
        relative = path.relative_to(root)
        group = relative.parts[0] if len(relative.parts) > 1 else "(root)"
        groups[group] = groups.get(group, 0) + count_file(path)
    return groups


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--per-component", action="store_true",
        help="group counts by first directory level below AppKit/",
    )
    args = parser.parse_args()

    total = 0
    if args.per_component:
        for group, count in sorted(grouped_counts(ROOT).items()):
            print(f"{group}: {count}")
            total += count
    else:
        total = sum(count_file(path) for path in iter_source_files(ROOT))
    print(total)
    return 0


if __name__ == "__main__":
    sys.exit(main())
