# pearOS guest baseline

On 2026-12-30, the existing sibling pearOS ISO
`build/pearos-appearance-live.iso` (SHA-256
`9700085d149a663b0e9ab9ab9040c9f1d83d9237cc11917230e02ea9016ec096`)
was booted with QEMU MCP: x86-64 `q35`, TCG, `Haswell`, two CPUs, 2 GiB,
OVMF, VirtIO GPU and VirtIO tablet. The ISO is an existing build artifact;
this run did not establish that its binaries match the current sibling
checkout or staged files.

After the serial console reported `WindowServer: connected to PearHID`, the
guest serial shell ran:

```sh
OPEN_DEBUG=1 /usr/libexec/pearos/appkit-smoke &
```

Observed serial markers, in order:

```text
AppKitSmokeTest: PASS TextKit runtime classes and font selectors
AppKitSmokeTest: PASS TextKit text-container origin
AppKitSmokeTest: PASS TextKit glyphs=14 width=85.96
AppKitSmokeTest: PASS CoreGraphics display-mode=1280x800
AppKitSmokeTest: READY visible=1
AppKitSmokeTest: PASS key-code=7
```

The key marker followed a QEMU `x` key event. A 1280×720 QMP screenshot
taken after `READY` showed a titled `pearOS AppKit` window with a green
content area and a red swatch; samples at `(300,450)` and `(180,560)` were
RGB `(31,184,61)` and `(242,46,20)`. A later screenshot no longer showed
the window, but this alone does not prove a close event or identify the
cause. A second launch with `DYLD_PRINT_LIBRARIES=1` reached `READY`;
the serial output did not establish a dyld load path.

The sibling smoke binary exercises the **existing pearOS implementation**,
not this repository's planned framework. This run is a baseline for guest
setup, drawing and keyboard delivery, not a pass for our framework-load or
first-window gates. Neither mouse input, explicit close behavior, Tahoe ABI
compatibility nor this repository's framework was tested.

To repeat, boot the existing ISO using QEMU MCP with the configuration above
and a disposable copy of the matching OVMF variable store, wait for the
PearHID marker, send the command to the serial console, wait for `READY`,
capture a QMP screendump, and send `x` while the window is focused. Stop the
VM afterward. The sibling script
`scripts/test-virtio-gpu-qemu.sh` documents the underlying guest setup and
smoke markers; our run did not execute that full script.
