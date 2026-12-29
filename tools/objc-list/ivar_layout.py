#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Decode static Objective-C nibble-encoded ivar layout strings."""


def decode_layout(image, pointer, instance_size):
    """Read bounded skip/scan runs; do not infer runtime ownership or offsets."""
    if not pointer:
        return None
    result = {"address": hex(pointer), "raw_hex": "", "runs": [], "status": "ok"}
    raw = bytearray()
    word = 0
    # Each nonzero byte advances at least one word. A valid layout therefore
    # cannot contain more runs than the rounded-up instance size in words.
    bound = (instance_size + 7) // 8 + 1
    # Limit work on corrupt sizes; retain a distinct status instead of
    # silently treating the truncated bytes as a complete layout.
    limit = min(bound, 65536)
    try:
        for index in range(limit):
            byte = image.read(pointer + index, 1)[0]
            raw.append(byte)
            if not byte:
                break
            skip, scan = byte >> 4, byte & 15
            word += skip
            result["runs"].append({"skip_words": skip, "scan_words": scan,
                                   "scan_start_word": word})
            word += scan
            if word > (instance_size + 7) // 8:
                result["status"] = "out_of_bounds"
                break
        else:
            result["status"] = "limit_exceeded" if limit < bound else "unterminated"
    except (ValueError, OSError, IndexError, OverflowError) as error:
        result["status"] = "unreadable"
        result["error"] = str(error)
    result["raw_hex"] = raw.hex()
    return result
