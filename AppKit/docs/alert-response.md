<!-- SPDX-License-Identifier: MIT -->
# NSAlert response and layout slice

The alert now builds a resizable content view from its message, informative
text, accessory view, suppression control, and up to three buttons. Button
actions return Tahoe's first/second/third response values (1000, 1001, 1002).
When a parent implements `beginSheet:completionHandler:` and
`endSheet:returnCode:`, the alert attaches its panel and forwards the selected
response to the completion handler. The focused fixture uses a small sheet
host to check the second-button result and the three-button limit.

Tahoe metadata came from `ipsw class-dump` on
`temp/dyld-local/dyld_shared_cache_x86_64h`; Rizin used
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. Tahoe
`addButtonWithTitle:` at `0x7ff8070cb27c` branches on the three stored button
slots and returns `0x3e8`, `0x3e9`, or `0x3ea` (1000–1002). `runModal` at
`0x7ff8070cb43f` enters the modal run-loop bridge; sheet presentation at
`0x7ff8070def00` enters the sheet/modal bridge. The local implementation
uses the same button response values and calls the application modal bridge
when that selector exists.

The local panel uses adaptive text and button layout with a 64-point image
column. Text width comes from CoreText's measured natural line widths, then
CoreText line breaks at that width determine each text field's height. This
replaces the character-count estimate while keeping button and icon rows in
the same layout pass. An explicit `icon` takes precedence across style changes; setting it
to `nil` restores the style default. Warning and informational styles request
`NSApplicationIcon`, following Tahoe's documented shared default appearance.
Critical style requests `IconAlertCautionBadge` first. If that resource is
missing and both `NSApplicationIcon` and `NSCaution` resolve, the alert draws a
64-point application icon with a proportional caution badge at its lower right
into a bitmap image; if either component is unavailable, the standalone
caution icon is used. `NSImage imageNamed:` resolves common file-backed formats
from the main bundle; it does not yet resolve Tahoe image catalogs or symbol
assets. The composition is a local fallback strategy, not a guest-verified
match for Tahoe's badge artwork or placement.

`icon` uses Tahoe's retained NSImage property and the existing `_imageView`
ivar; its dimensions are capped for layout and the view uses proportional
downscaling. The `layout` implementation at Tahoe `0x7ff8070cb58d` consults
alert state and image/help controls before rebuilding content. `setAlertStyle:`
at `0x7ff807621e93` stores the style directly, while Tahoe's `NSImage
imageNamed:` entry is at `0x7ff806da0eaf`. Static metadata and strings were
read from `temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`); Rizin
used the exact extracted `temp/extracted/AppKit` artifact (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` and `ipsw dyld a2s` identify Tahoe
`-[NSImage drawInRect:fromRect:operation:fraction:]` at `0x7ff806f0d458`;
Rizin shows that entry forwarding to the image-representation drawing path.
This confirms the drawing surface used by the local composition routine, not
the exact Tahoe badge recipe.
Apple documents warning and informational styles as sharing the default app
icon treatment and critical style as caution-badged ([NSAlert styles](https://developer.apple.com/documentation/appkit/nsalert/style)).

Full Tahoe constraint priorities, document delegate callbacks, HelpManager
integration, and suppression persistence remain incomplete. `NSAlert` exposes
whether to show a suppression button and the button itself, but no stable
preference key or suppression identifier. The checkbox state therefore stays
with the alert; applications must persist a choice using their own identity
and preferences. The fixture checks
explicit icon placement, sizing, and retention across style changes; default
resource lookup and guest appearance behavior have not been tested. See
`nsimage-named-resources.md` for lookup scope and evidence.

Static evidence uses the same 25G229 cache and extracted AppKit image recorded
above. Tahoe `setShowsSuppressionButton:` is at `0x7ff80762293f`; Rizin shows
it storing the flag at `self+0xe2` before forwarding to the update path. This
does not provide a persistence key or an application identity, so automatic
NSUserDefaults storage would invent a cross-alert key policy absent from the
public NSAlert surface.

For text layout, `ipsw dyld a2s` confirms the cached Tahoe
`NSAlert layout` implementation at `0x7ff8070cb58d`; Rizin disassembly of that
exact address branches on alert style, message-field, and image/help state
before rebuilding content. The local CoreText measurement is an implementation
choice for this slice, not a claim about Tahoe's private constraint constants.
The fixture compares short and long messages to check that measured width and
wrapping affect panel width and height; it remains unbuilt because the
available SDK stage is incomplete.

When `showsHelp` is enabled, the alert adds a help-style button to the lower
left of the action row. It forwards the click to the optional
`NSAlertDelegate -alertShowHelp:` callback with the alert itself, so the
delegate can read `helpAnchor`. A visible suppression button receives a full
text row above the actions and toggles its local `state`. Tahoe's optional
delegate selector was recovered with `ipsw class-dump --proto`; `layout` at
`0x7ff8070cb58d` checks alert state and accesses the suppression button at
ivar offset `0xe8`. The matching cache SHA-256 is
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`, and the
Rizin target `temp/extracted/AppKit` SHA-256 is
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. The
fixture checks callback delivery, anchor visibility, suppression geometry, and
state toggling; it has not been built with the incomplete SDK.

`setShowsHelp:` at Tahoe `0x7ff807153d6b` only stores the boolean at `self+0xe1`.
The local setter now does the same state update and invalidates layout; the
layout pass lazily creates the help button when the flag is enabled. This
keeps property changes free of view allocation and follows the observed setter
boundary. Rizin used `temp/extracted/AppKit` with SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`; Tahoe
class metadata came from `temp/dyld-local/dyld_shared_cache_x86_64h` with SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.
