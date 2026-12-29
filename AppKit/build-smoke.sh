#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Check that the pearOS toolchain can link an Objective-C Mach-O dylib.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
source "$PEAROS_ROOT/scripts/lib/darwin-toolchain.sh"

cc=$(find_darwin_cc)
ld=$(find_darwin_ld64)
objdump=${LLVM_OBJDUMP:-llvm-objdump}
nm=${LLVM_NM:-llvm-nm}
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
out=${APPKIT_SMOKE_OUT:-$root/build/smoke}
target=${APPKIT_MACOS_VERSION:-26.5}
install_name=@rpath/PearsAppKitBuildProbe.dylib
lib="$out/PearsAppKitBuildProbe.dylib"

for dependency in libobjc.A.dylib libSystem.B.dylib; do
    if [[ ! -f "$stage/usr/lib/$dependency" ]]; then
        echo "AppKit smoke: missing staged PureDarwin $dependency in $stage/usr/lib" >&2
        exit 1
    fi
done

mkdir -p "$out"
"$cc" --target="x86_64-apple-macosx$target" -Wall -Wextra -Werror \
    -fno-autolink -c "$root/tests/build-probe.m" -o "$out/build-probe.o"
"$ld" -arch x86_64 -dylib -platform_version macos "$target" "$target" \
    -install_name "$install_name" -o "$lib" "$out/build-probe.o" \
    -syslibroot "$stage" -L"$stage/usr/lib" -L"$stage/usr/lib/system" \
    "$stage/usr/lib/libSystem.B.dylib" "$stage/usr/lib/libobjc.A.dylib"

header=$("$objdump" --macho --private-header "$lib")
dependencies=$("$objdump" --macho --dylibs-used "$lib")
symbols=$("$nm" --defined-only "$lib")
grep -Eq 'X86_64.*DYLIB' <<< "$header"
grep -Fq "$install_name" <<< "$dependencies"
grep -Fq '/usr/lib/libobjc.A.dylib' <<< "$dependencies"
grep -Fq '/usr/lib/libSystem.B.dylib' <<< "$dependencies"
grep -Fq '_OBJC_CLASS_$_PearsAppKitBuildProbe' <<< "$symbols"
printf 'PASS: x86_64 Objective-C Mach-O linked to staged PureDarwin: %s\n' "$lib"
