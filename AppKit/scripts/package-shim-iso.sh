#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build a disposable guest ISO that swaps our custom AppKit into a copy of the
# pearOS root image and adds minimal test-only UIFoundation/CollectionViewCore
# shims plus the AppKit smoke fixture. No VM or ISO is booted here.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
: "${PEAROS_DARWIN_SDK:?Set PEAROS_DARWIN_SDK to the PureDarwin OSS SDK}"
ramdisk=${PEAROS_RAMDISK:-$PEAROS_ROOT/build/kexts/ramdisk.ext4}
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
target=${APPKIT_MACOS_VERSION:-26.5}
out=${APPKIT_SHIM_OUT:-$root/build/shim-iso}
appkit=${APPKIT_BINARY:-$root/build/responder/AppKit.framework/Versions/C/AppKit}
identity=${APPKIT_IDENTITY_OBJECT:-$root/build/responder/identity.o}
cc=$(find_darwin_cc 2>/dev/null || true)
ld=$(find_darwin_ld64 2>/dev/null || true)
if [[ -z $cc || -z $ld ]]; then
    # shellcheck disable=SC1091
    source "$PEAROS_ROOT/scripts/lib/darwin-toolchain.sh"
    cc=${DARWIN_CC:-$(find_darwin_cc)}
    ld=${LD64_LLD:-$(find_darwin_ld64)}
fi

for input in "$ramdisk" "$appkit" "$identity" \
    "$root/tests/shims/UIFoundationShim.m" \
    "$root/tests/shims/CollectionViewCoreShim.m" \
    "$root/tests/shims/appkit_smoke.m"; do
    [[ -f $input ]] || { echo "missing input: $input" >&2; exit 1; }
done

rm -rf "$out"
mkdir -p "$out/build"
compile=(--target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK"
    -fobjc-arc -fblocks -Wall -Wextra -Werror -I"$root/include"
    -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include"
    -isystem "$stage/usr/include" -F"$stage/System/Library/Frameworks")
"$cc" "${compile[@]}" -c "$root/tests/shims/UIFoundationShim.m" \
    -o "$out/build/UIFoundationShim.o"
"$cc" "${compile[@]}" -c "$root/tests/shims/CollectionViewCoreShim.m" \
    -o "$out/build/CollectionViewCoreShim.o"
"$cc" "${compile[@]}" -c "$root/tests/shims/appkit_smoke.m" \
    -o "$out/build/appkit_smoke.o"

link_frame=(-arch x86_64 -dylib -platform_version macos "$target" "$target"
    -syslibroot "$stage" -F"$stage/System/Library/Frameworks"
    -L"$stage/usr/lib" -L"$stage/usr/lib/system")
uif_fw=$out/build/UIFoundation.framework
cvc_fw=$out/build/CollectionViewCore.framework
mkdir -p "$uif_fw/Versions/A" "$cvc_fw/Versions/A"
"$ld" "${link_frame[@]}" \
    -install_name /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation \
    -compatibility_version 1.0.0 -current_version 1.0.0 \
    "$out/build/UIFoundationShim.o" \
    -framework Foundation -framework CoreText -framework CoreGraphics -framework CoreFoundation \
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib" \
    -o "$uif_fw/Versions/A/UIFoundation"
"$ld" "${link_frame[@]}" \
    -install_name /System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A/CollectionViewCore \
    -compatibility_version 1.0.0 -current_version 1.0.0 \
    "$out/build/CollectionViewCoreShim.o" \
    -framework Foundation -framework CoreGraphics -framework CoreFoundation \
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib" \
    -o "$cvc_fw/Versions/A/CollectionViewCore"

# A local reexport sysroot lets ld64 link the smoke fixture against our AppKit
# binary without any extracted Apple framework binary.
sysroot=$out/sysroot
for fw in UIFoundation CollectionViewCore; do
    dest=$sysroot/System/Library/PrivateFrameworks/$fw.framework
    mkdir -p "$dest/Versions/A"
    cp "$out/build/$fw.framework/Versions/A/$fw" "$dest/Versions/A/$fw"
    ln -sfn A "$dest/Versions/Current"
    ln -sfn "Versions/Current/$fw" "$dest/$fw"
done
fixture_link=(-arch x86_64 -platform_version macos "$target" "$target"
    -syslibroot "$sysroot"
    -F"$sysroot/System/Library/PrivateFrameworks"
    -F"$stage/System/Library/Frameworks"
    -L"$stage/usr/lib" -L"$stage/usr/lib/system"
    -framework CoreServices -framework Security -lFoundation
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib")
"$ld" "${fixture_link[@]}" "$out/build/appkit_smoke.o" "$identity" "$appkit" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/build/appkit-smoke"

# Copy the disposable root image and inject our AppKit, the test shims and
# the smoke fixture. Baseline guest fixtures keep their original paths.
rootfs=$out/rootfs.ext4
cp "$ramdisk" "$rootfs"
inject_file() {
    local source=$1 destination=$2
    debugfs -w "$rootfs" -R "rm $destination" >/dev/null 2>&1 || true
    debugfs -w "$rootfs" -R "write $source $destination" >/dev/null 2>&1
    debugfs -w "$rootfs" -R "sif $destination mode 0100755" >/dev/null 2>&1
}
inject_file "$appkit" /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit
for fw in UIFoundation CollectionViewCore; do
    base=/System/Library/PrivateFrameworks/$fw.framework
    debugfs -w "$rootfs" -R "mkdir $base" >/dev/null 2>&1
    debugfs -w "$rootfs" -R "mkdir $base/Versions" >/dev/null 2>&1
    debugfs -w "$rootfs" -R "mkdir $base/Versions/A" >/dev/null 2>&1
    inject_file "$out/build/$fw.framework/Versions/A/$fw" "$base/Versions/A/$fw"
done
inject_file "$out/build/appkit-smoke" /usr/libexec/pearos/pears-shim-smoke
for fixture in pears-uifoundation-font-lookup pears-collectionviewcore-reexport; do
    if [[ -f $root/build/responder/$fixture ]]; then
        inject_file "$root/build/responder/$fixture" \
            "/usr/libexec/pearos/$fixture"
    fi
done

efi=$out/pearboot.efi
PEARBOOT_ROOTFS="$rootfs" bash "$PEAROS_ROOT/scripts/build-pearboot.sh" \
    --output "$efi" > "$out/pearboot.log" 2>&1
work=$out/iso-work
mkdir -p "$work/EFI/BOOT"
truncate -s 512M "$work/esp.img"
mformat -i "$work/esp.img" -F ::
mmd -i "$work/esp.img" ::/EFI
mmd -i "$work/esp.img" ::/EFI/BOOT
mcopy -i "$work/esp.img" "$efi" ::/EFI/BOOT/BOOTX64.EFI
cp "$efi" "$work/EFI/BOOT/BOOTX64.EFI"
iso=$out/pears-appkit-shim.iso
xorriso -as mkisofs -iso-level 3 -R -J -V PEAROS_X86_64 \
    -o "$iso" -e esp.img -no-emul-boot "$work" > "$out/iso.log" 2>&1
rm -rf "$work" "$rootfs" "$efi"
printf 'ISO: %s\nRun inside the guest: /usr/libexec/pearos/pears-shim-smoke\n' "$iso"
