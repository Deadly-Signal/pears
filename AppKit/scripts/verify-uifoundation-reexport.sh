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

if ! awk -v wanted="$install_name" '
    /cmd LC_REEXPORT_DYLIB/ { reexport = 1; next }
    /^Load command / { reexport = 0 }
    reexport && index($0, wanted) { found = 1 }
    END { exit !found }
' <<< "$load_commands"; then
    echo "AppKit does not reexport UIFoundation" >&2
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

echo "UIFoundation reexport: PASS NSFont fixture resolves through AppKit's reexport load command"
if "$objdump" --macho --private-headers "$1" | awk -v wanted="$install_name" '
    /cmd LC_LOAD_DYLIB/ { load = 1; next }
    /^Load command / { load = 0 }
    load && index($0, wanted) { found = 1 }
    END { exit !found }
'; then
    echo "UIFoundation ABI note: ld64.lld also emitted a regular load command for the reexported install name" >&2
fi
