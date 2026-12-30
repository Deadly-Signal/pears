<!-- SPDX-License-Identifier: MIT -->
# Color spaces and color wells

This slice validates ICC profile headers before passing profiles to CoreGraphics,
retains the declared profile bytes for coding, fixes named gray/Adobe RGB/DCI-P3
lookups, and distinguishes unnamed spaces by profile data or native identity.
The validator checks profile extent, `acsp`, RGB/GRAY/CMYK model, and XYZ/Lab
PCS. It does not parse ICC tags or implement profile-based color transforms.
The staged CoreGraphics implementation accepts the ICC data API but represents
only the color model for profiles it cannot parse, so conversion accuracy is not
claimed for arbitrary profiles.

`NSColorWell` synchronizes registered active wells through a weak shared set,
sends continuous changes immediately and deferred changes on deactivation,
enforces alpha support, and draws its mixed state, border, and optional image.
`NSColorPanel` now owns a built-in grid surface with grayscale, RGB, CMYK, and
HSB presentations. A click maps back to panel color; picker masks reject
unsupported modes and choose the first available mode. `orderColorPanelOnActivate`
orders the shared panel forward. Custom picker plug-ins, named color-list
contents, precise CMYK/HSB component controls, persistence, and picker visual
parity remain incomplete.

## Static reference evidence

Reference: macOS Tahoe 26, build 25G229, x86-64h. `ipsw class-dump` queried
`temp/dyld-local/dyld_shared_cache_x86_64h` directly. The exact extracted
comparison image was `temp/extracted/AppKit`.

| Artifact | SHA-256 |
| --- | --- |
| `temp/dyld-local/dyld_shared_cache_x86_64h` | `9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3` |
| `temp/extracted/AppKit` | `398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646` |
| `temp/ipsw-nscolorwell-current.txt` | `1baf2555691e4f230d9219a94b4f314da254103d1687fc414ced8c0cece48e99` |
| `temp/ipsw-nscolorspace-current.txt` | `cb70deac31d667b06afb9fd228d0bffd59b663c730aaeac3ccc0ce55fc99876d` |

The class dump confirms `_visualProvider` is
`NSObject<NSColorWellVisualProvider> *` at `+0x270`, followed by the three
signed-byte fields for panel ordering, mixed state, and alpha support. It also
lists `activate:`, `acceptColor:atPoint:`, and
`_takeColorFromAndSendActionIfContinuous:`. Rizin was run against the exact
extracted image with `-q -e bin.strings=false -e scr.color=0` and disassembled
`activate:` at `0x7ff80750806e`, `colorPanelColorChanged:` at
`0x7ff807507c57`, and `_takeColorFromAndSendActionIfContinuous:` at
`0x7ff807507bba`. The latter reads color from its argument and gates its action
path on the continuous flag; the class callback routes panel changes through
active wells. `NSColorPanel -setColor:` at `0x7ff8076ff02c` checks the
continuous flag while routing its active internal well and then action path;
`NSColorWell +_deactivateAllColorWells` at `0x7ff807508986` snapshots the
shared well list before deactivation. These findings informed the local weak
registry and action routing. The local grid picker is a repository-created
surface; reference disassembly does not establish its visual equivalence.

## Checks

`AppKit/scripts/test-icc-profile-host.sh` exercises valid gray/RGB/CMYK headers,
truncation, oversized extent, bad signature, unsupported model, and unsupported
PCS. `nscolorspace.m` and `nscolorwell.m` are cross-linked fixture coverage in
`build-responder.sh`; they cover profile round-trip/container trimming, named
space distinction, panel synchronization, continuous/deferred dispatch, alpha,
and well state. The color-well fixture also checks mode-mask fallback and two
simultaneously active wells receiving shared picker updates. These are
cross-link checks, not guest UI acceptance.
