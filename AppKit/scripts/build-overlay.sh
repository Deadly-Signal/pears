#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Bootstrap an overlay framework from existing pearOS AppKit objects and
# compile this repository's original first-window fixture. Generated artifacts
# stay under AppKit/build and never substitute for a clean-room implementation.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
source "$PEAROS_ROOT/scripts/lib/darwin-toolchain.sh"
cc=$(find_darwin_cc)
ld=$(find_darwin_ld64)
objdump=${LLVM_OBJDUMP:-llvm-objdump}
nm=${LLVM_NM:-llvm-nm}
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
obj=${PEAROS_OBJ_DIR:-$PEAROS_ROOT/build/darwin/.obj/desktop-frameworks}
out=${APPKIT_OVERLAY_OUT:-$root/build/overlay}
overlay=$out/System/Library/Frameworks/AppKit.framework
fixture=$out/pears-first-window
target=${APPKIT_MACOS_VERSION:-26.5}

if [[ ! -f $stage/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit ]]; then
    echo "missing staged baseline AppKit in $stage" >&2
    exit 1
fi
if [[ ! -d $obj/appkit || ! -d $obj/coreui ]]; then
    echo "missing sibling AppKit object directories in $obj" >&2
    exit 1
fi

if [[ -e $out ]]; then
    echo "output already exists: $out (choose a fresh APPKIT_OVERLAY_OUT)" >&2
    exit 1
fi
mkdir -p "$out/System/Library/Frameworks"
cp -a "$stage/System/Library/Frameworks/AppKit.framework" "$overlay"
"$cc" --target="x86_64-apple-macosx$target" -Wall -Wextra -Werror \
    -c "$root/src/identity.c" -o "$out/identity.o"

# Use existing object inputs only as a bootstrap. Exclude the old smoke object.
objects=()
for object in "$obj"/appkit/*.o "$obj"/coreui/*.o; do
    case ${object##*/} in
        appkit-smoke.o|NSTypesetter.o|NSATSTypesetter.o) continue ;;
    esac
    objects+=("$object")
done
"$ld" -arch x86_64 -dylib -platform_version macos "$target" "$target" \
    -install_name /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
    -compatibility_version 45.0.0 -current_version 2685.70.102 \
    -undefined dynamic_lookup -syslibroot "$stage" \
    -L"$stage/usr/lib" -L"$stage/usr/lib/system" \
    -F"$stage/System/Library/Frameworks" \
    -lCoreGraphics -lCoreText -lOnyx2D -lFoundation -lCoreFoundation \
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib" \
    "$out/identity.o" "${objects[@]}" \
    -o "$overlay/Versions/A/AppKit"

"$cc" --target="x86_64-apple-macosx$target" -mmacosx-version-min="$target" \
    -O2 -fobjc-runtime=macosx-10.15 -fobjc-exceptions -fno-builtin \
    -c "$root/tests/first-window.m" -o "$out/first-window.o"
"$ld" -arch x86_64 -platform_version macos "$target" "$target" \
    -syslibroot "$stage" \
    -F"$out/System/Library/Frameworks" \
    -F"$stage/System/Library/Frameworks" \
    -L"$stage/usr/lib" -L"$stage/usr/lib/system" \
    "$out/first-window.o" -framework AppKit -framework Foundation \
    -framework CoreGraphics -lCoreFoundation \
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib" \
    -o "$fixture"

# Check the projected identity, version, and fixture linkage on the host.
"$objdump" --macho --private-headers "$overlay/Versions/A/AppKit" > "$out/AppKit.headers"
grep -Eq 'LC_ID_DYLIB' "$out/AppKit.headers"
grep -Fq 'name /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit' "$out/AppKit.headers"
grep -Fq 'compatibility version 45.0.0' "$out/AppKit.headers"
"$nm" --defined-only "$overlay/Versions/A/AppKit" > "$out/AppKit.symbols"
grep -Fq '_PearsAppKitIdentityVersion' "$out/AppKit.symbols"
"$objdump" --macho --dylibs-used "$fixture" > "$out/fixture.deps"
grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit' "$out/fixture.deps"
printf 'Projected bootstrap framework: %s\nFixture: %s\n' "$overlay/Versions/A/AppKit" "$fixture"
