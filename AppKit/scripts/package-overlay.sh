#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Package the projected bootstrap framework and original fixture into a
# disposable pearOS root image and UEFI-bootable ISO. Inputs are sibling build
# artifacts; generated outputs stay under AppKit/build and never enter git.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
ramdisk=${PEAROS_RAMDISK:-$PEAROS_ROOT/build/kexts/ramdisk.ext4}
out=${APPKIT_OVERLAY_OUT:-$root/build/overlay}
package=$out/package
rootfs=$package/rootfs.ext4
efi=$package/pearboot.efi
iso=$package/pears-appkit-overlay.iso
target=${APPKIT_MACOS_VERSION:-26.5}

PEAROS_ROOT="$PEAROS_ROOT" APPKIT_OVERLAY_OUT="$out" "$root/scripts/build-overlay.sh"
[[ -f $ramdisk ]] || { echo "missing pearOS root image $ramdisk" >&2; exit 1; }
mkdir -p "$package"
cp "$ramdisk" "$rootfs"
debugfs -w "$rootfs" \
    -R "rm /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit" >/dev/null
debugfs -w "$rootfs" \
    -R "write $out/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit" >/dev/null
debugfs -w "$rootfs" \
    -R "sif /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit mode 0100755" >/dev/null
debugfs -w "$rootfs" \
    -R "write $out/pears-first-window /usr/libexec/pearos/pears-first-window" >/dev/null
debugfs -w "$rootfs" \
    -R "sif /usr/libexec/pearos/pears-first-window mode 0100755" >/dev/null

if [[ ${APPKIT_PARTIAL_ONLY:-0} == 1 ]]; then
    : "${PEAROS_DARWIN_SDK:?Set PEAROS_DARWIN_SDK for the partial AppKit}"
    APPKIT_RESPONDER_OUT="$package/responder" "$root/scripts/build-responder.sh"
    guest=/usr/libexec/pearos/responder
    debugfs -w -f /dev/stdin "$rootfs" <<EOF
mkdir $guest
write "$package/responder/pears-responder" $guest/pears-responder
sif $guest/pears-responder mode 0100755
EOF
    debugfs -w -f /dev/stdin "$rootfs" <<EOF
rm /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit
write "$package/responder/AppKit.framework/Versions/C/AppKit" /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit
sif /System/Library/Frameworks/AppKit.framework/Versions/A/AppKit mode 0100755
EOF
fi

PEARBOOT_ROOTFS="$rootfs" bash "$PEAROS_ROOT/scripts/build-pearboot.sh" \
    --output "$efi" > "$package/pearboot.log" 2>&1
work=$package/iso-work
mkdir -p "$work/EFI/BOOT"
# The projected EFI is larger than the generic recipe's tight FAT estimate;
# use a fixed 512 MiB ESP so the firmware image has ample filesystem slack.
truncate -s 512M "$work/esp.img"
mformat -i "$work/esp.img" -F ::
mmd -i "$work/esp.img" ::/EFI
mmd -i "$work/esp.img" ::/EFI/BOOT
mcopy -i "$work/esp.img" "$efi" ::/EFI/BOOT/BOOTX64.EFI
cp "$efi" "$work/EFI/BOOT/BOOTX64.EFI"
xorriso -as mkisofs -iso-level 3 -R -J -V PEAROS_X86_64 \
    -o "$iso" -e esp.img -no-emul-boot "$work" > "$package/iso.log" 2>&1
printf 'Root image: %s\nBoot image: %s\nISO: %s\n' "$rootfs" "$efi" "$iso"
printf 'Target guest version: %s\n' "$target"
