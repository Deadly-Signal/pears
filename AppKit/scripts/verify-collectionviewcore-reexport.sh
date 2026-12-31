#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "usage: $0 <AppKit-dylib> <fixture> <staged-CollectionViewCore-dylib>" >&2
    exit 2
fi

objdump=${LLVM_OBJDUMP:-llvm-objdump}
nm=${LLVM_NM:-llvm-nm}
install_name=/System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A/CollectionViewCore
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

if [[ -f "$3" ]]; then
    if [[ $reexports != 1 || $loads != 0 ]]; then
        echo "staged CollectionViewCore requires exactly one LC_REEXPORT_DYLIB and no LC_LOAD_DYLIB (found $reexports reexports, $loads loads)" >&2
        exit 1
    fi
    if ! "$nm" -u "$2" | grep -Fq '_OBJC_CLASS_$_NSCollectionLayoutSize'; then
        echo "CollectionViewCore fixture does not reference its Objective-C class" >&2
        exit 1
    fi
    echo "CollectionViewCore reexport: PASS"
else
    if [[ $reexports != 0 || $loads != 0 ]]; then
        echo "CollectionViewCore is unavailable but AppKit contains a CollectionViewCore load command" >&2
        exit 1
    fi
    echo "CollectionViewCore reexport: SKIPPED (staged private framework unavailable at $3)"
fi
