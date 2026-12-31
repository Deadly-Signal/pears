#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
if [[ $# != 2 ]]; then
    echo "usage: $0 <AppKit-dylib> <font-lookup-fixture>" >&2
    exit 2
fi

objdump=${LLVM_OBJDUMP:-llvm-objdump}
nm=${LLVM_NM:-llvm-nm}
install_name=/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation
load_commands=$("$objdump" --macho --private-headers "$1")

counts=$(awk -v wanted="$install_name" '
    /^Load command / { command = "" }
    /cmd LC_[A-Z_]+/ { command = $2 }
    index($0, wanted) {
        if (command == "LC_REEXPORT_DYLIB") reexports++
        if (command == "LC_LOAD_DYLIB") loads++
    }
    END { printf "%d %d", reexports, loads }
' <<< "$load_commands")
read -r reexports loads <<< "$counts"
if [[ $reexports != 1 ]]; then
    echo "AppKit must contain exactly one UIFoundation LC_REEXPORT_DYLIB (found $reexports)" >&2
    exit 1
fi
if [[ $loads != 0 ]]; then
    echo "AppKit must not contain a duplicate UIFoundation LC_LOAD_DYLIB (found $loads)" >&2
    exit 1
fi

defined_symbols=$("$nm" --defined-only "$1")
if grep -Eq '(^| )_OBJC_CLASS_\$_NSFont$|(^| )_OBJC_METACLASS_\$_NSFont$' <<< "$defined_symbols"; then
    echo "AppKit must not define NSFont; it is supplied by UIFoundation" >&2
    exit 1
fi
if ! "$nm" -u "$2" | grep -Fq '_OBJC_CLASS_$_NSFont'; then
    echo "font fixture does not reference UIFoundation's NSFont class" >&2
    exit 1
fi
if ! "$objdump" --macho --private-headers "$2" | grep -Fq \
        /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit; then
    echo "font fixture does not depend on the repository AppKit" >&2
    exit 1
fi

echo "UIFoundation reexport: PASS exactly one reexport, no duplicate load, NSFont fixture dependency"
