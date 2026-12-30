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
column when `icon` is set. `icon` uses Tahoe's retained NSImage property and
the existing `_imageView` ivar; its dimensions are capped for layout and the
view uses proportional downscaling. The `layout` implementation at Tahoe
`0x7ff8070cb58d` consults alert state and its image/help controls before
rebuilding content. The cache used for selector/type evidence is
`temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`.

Full Tahoe constraint priorities, generated warning/informational defaults,
document delegate callbacks, and the help row remain incomplete. The host
fixture checks explicit icon placement and sizing; guest appearance behavior
has not been tested.
