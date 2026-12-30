<!-- SPDX-License-Identifier: MIT -->
# AppKit ivar type encodings

This pass aligns a few pointer and aggregate encodings with Tahoe 26.7 while
preserving the already measured x86-64 instance sizes and offsets. `NSAlert`
uses `NSSize` for its two 16-byte size fields and a block-typed completion
handler. `NSBox._visualProvider` is protocol-qualified, and
`NSPathControl._pathAux` names its private auxiliary class. These declarations
do not add or reorder storage.

Evidence: `ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h AppKit
--class <Class> --re -V` reports `CGSize` at NSAlert offsets `0x50` and `0xb0`,
a block at `0x130`, `id<NSBoxVisualProvider>` at `0x238`, and
`NSPathControlAuxiliary *` at `0x270`. The source cache is Tahoe 26.7 x86-64:
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`). Its
extracted AppKit image is `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a66d0a8d5ffe606e7d43bce6d453e334bbda3646`). Rizin
inspection of `-[NSAlert beginSheetModalForWindow:completionHandler:]` at
`0x7ff8070def00` confirms the completion block is captured and invoked as a
block. This is static type and layout evidence, not a runtime compatibility
claim.
