# Controls and documents slice

This pass implements the three "Controls and documents" gates in
[`AppKit/progress.json`](../progress.json):

- `controls` — keyboard focus, control behavior, and accessibility.
- `text` — editing, selection, and text layout through CoreText.
- `documents` — document lifecycle, pasteboard, and drag and drop.

The work was verified by strict PureDarwin cross-compilation, fixture
cross-linking into the repository AppKit binary, and portable host C tests.
Per the active task directive, no guest VM was booted and the Objective-C
fixtures were not executed on pearOS in this pass. That runtime boundary is
recorded below rather than treated as verified.

## Controls and keyboard routing

- `NSResponder`, `NSWindow`, `NSApplication`, and `NSView` now carry keyboard
  focus and route key view traversal, Tab/Shift-Tab and Control-Tab, full
  keyboard access checks, default/cancel button key equivalents, menu key
  equivalents, field-editor creation/attachment and resignation vetoes, and
  responder-chain action lookup through key/main windows and delegates.
- `NSControl`, `NSCell`, `NSActionCell`, and `NSButton`/`NSButtonCell` implement
  cell creation, sizing, value/formatter synchronisation, editing callbacks,
  keyboard activation, pointer tracking, button types/states, key equivalents,
  focus drawing, checkbox/radio marks, and control accessibility actions.
- `NSSlider`, `NSStepper`, `NSSegmentedControl`, and `NSPopUpButton` expose
  range/selection accessibility roles, values, children and increment/decrement
  actions, plus keyboard, mouse, rendering, and action behavior.
- `NSMatrix`, `NSForm`, `NSBrowser`, `NSTableView`, and `NSOutlineView` add
  keyboard selection/navigation, disclosure/edit entry, column movement, cell
  or row drawing, delegate validation, and accessibility children/value paths.
- `NSAccessibility`, `NSAccessibilityElement`, proxy/mock elements, and the
  new `NSAccessibilityView.m` categories provide AX role constants (`AX*`),
  role descriptions, notification/action bridging, hit testing, focused and
  selected state, view/window/application/text/menu accessibility trees, and
  safe optional service lookup.

## Text layout and editing

- New `NSLayoutManager.m` and `NSTextContainer.m` implement CoreText line
  breaking, line fragment/used rects, UTF-16 glyph mapping, point/index
  hit testing, bounding/rect arrays, invalidation, storage/container
  registration, temporary attributes, delegate completion, and offscreen glyph
  drawing.
- `NSTextView` adds selection anchors, shift/word/line/visual movement,
  double/triple click and drag selection, deletion, undo/redo snapshots, plain
  and rich (RTF/RTFD/HTML fallback) pasteboard operations, marked-text/IME
  methods, text container inset handling, and CoreText drawing/selection/caret
  support.
- `NSTextFinder`, `NSTextInputContext`, and `NSTextCheckingController` add
  option-aware search/replace and wrap navigation, event and marked-text
  routing, and spell-check suggestions/contextual menus.
- `NSSecureTextView`/`NSSecureTextField`/cell enforce secure masking, copy/cut
  refusal, secure-input hooks and lock indicators; token field/view classes
  implement token ranges, completion and attachment state; `NSComboBox` adds
  completion, selection, popup and keyboard behavior.
- `NSUndoTextOperation`, `NSUndoTyping`, `NSUndoReplaceCharacters`, and
  `NSUndoSetAttributes` validate ranges, coalesce typing, capture/restore
  attributed text, and restore selection for undo/redo.

## Documents, pasteboard, and drag/drop

- `NSDocument` implements atomic sibling-temp data saves, staged/atomic
  file-wrapper package replacement with permission preservation, operation
  aware save paths, autosave in place/elsewhere with cancellation and errors,
  close review, change-count/undo tracking, revert and locked/closed guards.
- `NSDocumentController` implements document class/type resolution with UTI and
  extension fallbacks, open/untitled/duplicate flows, recent URL persistence,
  document lookup, close/review/save-all coordination and menu validation.
- `NSWindowController`, `NSPersistentDocument`, and
  `NSDocumentTitlebarController` integrate close observers, document/window
  title and edited state, persistent-store lifecycle (when Core Data classes
  are available), and document action targeting.
- `NSOpenPanel` and `NSSavePanel` add directory listing/filtering, navigation,
  selection, visible controls, keyboard/mouse handling, delegate validation,
  extension/folder behavior, overwrite checks, and modal/sheet completion.
- `NSPasteboard` and the portable `NSPasteboardService.c` backend provide
  UID-scoped, locked, atomic, bounded cross-process named pasteboards with
  persisted ordered types/items and external generation reload.
- `NSDraggingInfo`, `NSDraggingSession`, `NSDraggingItem`, and the new
  `NSViewDragging.m` expose pasteboard/source/destination state, drag routing,
  source operation masks, callbacks, image-component snapshots and a pure-C
  drag state machine.
- `NSFilePromiseProvider`/`NSFilePromiseReceiver` implement file-backed
  promised-file staging, UUID handoff, name/path validation, overwrite policy,
  operation-queue callbacks and cleanup.

## Verification

Host C tests (run on this Linux host):

```sh
AppKit/scripts/test-controls-documents-host.sh
```

The host test passes the drag state machine and the pasteboard atomic roundtrip,
external sync, 480 concurrent locked updates, malformed/oversized rejection, and
cleanup; the existing window/responder host suite also passes.

The full framework build

```sh
PEAROS_ROOT=... PEAROS_DARWIN_SDK=... \
APPKIT_UIFOUNDATION_DYLIB=... AppKit/scripts/build-responder.sh
```

completed with exit code 0 and produced
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit` (SHA-256
`8079943bcd72a9099593be96ec7b860ab06552eb1fb2a077a5ce1342b1927031`). It
strict-compiled the new sources and cross-linked all 19 controls/documents
fixtures listed in the build script (`keyboard_focus`, `nsaccessibility_view`,
`nsbutton_state_behavior`, `nscontrol_editing`, `nscontrols_range`,
`nsdocument_lifecycle`, `nsdocument_window_integration`,
`nsdocumentcontroller_ops`, `nsdragging_session`, `nsfilepromise_transport`,
`nslayoutmanager`, `nsmatrix_form_browser`, `nsmenu_keyboard_ops`,
`nsopen_save_panel_ops`, `nspasteboard_lifecycle`, `nssecure_token_combo`,
`nstable_outline_editing`, `nstextfinder_input`, `nstextview_editing`). Tahoe
ivar/selector and role string checks used `ipsw class-dump` and `rizin`
disassembly during the pass; the new AX role names (`AXGroup`, `AXButton`,
etc.) match the Tahoe binary strings.

## Remaining boundaries

- Guest runtime execution of these Objective-C fixtures is still required for
  end-to-end pearOS/WindowServer behavior and is intentionally not claimed
  here.
- Open UIFoundation/CollectionViewCore and pearOS desktop service imports
  remain separate work; the layout implementation uses the legacy CoreText
  facade for UTF-16 mapping and does not yet cover full shaping/bidi/ligature
  cluster mapping.
- Live accessibility daemon IPC, system file-provider brokering, and full
  Tahoe CoreUI artwork remain service/visual gaps documented in the source
  TODOs.
