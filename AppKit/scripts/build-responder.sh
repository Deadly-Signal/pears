#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
: "${PEAROS_ROOT:?Set PEAROS_ROOT to the pearOS-XNU-Edition checkout}"
: "${PEAROS_DARWIN_SDK:?Set PEAROS_DARWIN_SDK to the PureDarwin SDK root}"
source "$PEAROS_ROOT/scripts/lib/darwin-toolchain.sh"
cc=$(find_darwin_cc)
ld=$(find_darwin_ld64)
nm=${LLVM_NM:-llvm-nm}
objdump=${LLVM_OBJDUMP:-llvm-objdump}
host_cc=${APPKIT_HOST_CC:-cc}
stage=${PEAROS_DARWIN_STAGE:-$PEAROS_ROOT/build/darwin/stage}
out=${APPKIT_RESPONDER_OUT:-$root/build/responder}
target=${APPKIT_MACOS_VERSION:-26.5}
uifoundation=${APPKIT_UIFOUNDATION_DYLIB:-$stage/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation}
collectionviewcore=${APPKIT_COLLECTIONVIEWCORE_DYLIB:-$stage/System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A/CollectionViewCore}
if [[ ! -f "$collectionviewcore" && -f "$root/../temp/extracted/CollectionViewCore" ]]; then
    collectionviewcore="$root/../temp/extracted/CollectionViewCore"
fi
framework=$out/AppKit.framework
binary=$framework/Versions/C/AppKit
if [[ ! -f "$uifoundation" ]]; then
    echo "Missing UIFoundation reexport input: $uifoundation" >&2
    echo "Set APPKIT_UIFOUNDATION_DYLIB to the target-compatible UIFoundation dylib." >&2
    exit 1
fi
mkdir -p "$framework/Versions/C"
uifoundation_sysroot=$out/reexport-sysroot
mkdir -p "$uifoundation_sysroot/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A"
ln -sf "$uifoundation" \
    "$uifoundation_sysroot/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation"
ln -sfn A \
    "$uifoundation_sysroot/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/Current"
ln -sfn Versions/Current/UIFoundation \
    "$uifoundation_sysroot/System/Library/PrivateFrameworks/UIFoundation.framework/UIFoundation"
collectionviewcore_link=()
if [[ -f "$collectionviewcore" ]]; then
    mkdir -p "$uifoundation_sysroot/System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A"
    ln -sf "$collectionviewcore" \
        "$uifoundation_sysroot/System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A/CollectionViewCore"
    ln -sfn A \
        "$uifoundation_sysroot/System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/Current"
    ln -sfn Versions/Current/CollectionViewCore \
        "$uifoundation_sysroot/System/Library/PrivateFrameworks/CollectionViewCore.framework/CollectionViewCore"
    collectionviewcore_link=(-reexport_framework CollectionViewCore)
else
    printf 'CollectionViewCore reexport unavailable: not found at %s; preserving build without a fabricated link\n' \
        "$collectionviewcore" >&2
fi

compile=(--target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK"
    -fobjc-arc -fblocks -Wall -Wextra -Werror -I"$root/include"
    -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include"
    -isystem "$stage/usr/include" -F"$stage/System/Library/Frameworks")
skylight="$stage/System/Library/PrivateFrameworks/SkyLight.framework"
link=(-arch x86_64 -platform_version macos "$target" "$target"
    -syslibroot "$uifoundation_sysroot"
    -F"$uifoundation_sysroot/System/Library/PrivateFrameworks"
    -F"$stage/System/Library/Frameworks"
    -L"$stage/usr/lib" -L"$stage/usr/lib/system"
    -framework CoreServices -framework Security -lFoundation
    "$stage/usr/lib/libobjc.A.dylib" "$stage/usr/lib/libSystem.B.dylib")

"$cc" "${compile[@]}" -c "$root/src/NSResponder.m" -o "$out/NSResponder.o"
"$cc" "${compile[@]}" -c "$root/src/NSEvent.m" -o "$out/NSEvent.o"
"$cc" "${compile[@]}" -c "$root/src/NSView.m" -o "$out/NSView.o"
"$cc" "${compile[@]}" -c "$root/src/NSWindow.m" -o "$out/NSWindow.o"
"$cc" "${compile[@]}" -c "$root/src/window/window_chrome.m" -o "$out/window_chrome.o"
# The staged CoreGraphics header has an overflowing DBL_MAX literal; keep it
# from turning into a warning in our clean build without changing that dependency.
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/NSGraphicsContext.m" -o "$out/NSGraphicsContext.o"
"$cc" "${compile[@]}" -c "$root/src/NSColor.m" -o "$out/NSColor.o"
"$cc" "${compile[@]}" -c "$root/src/NSColorList.m" -o "$out/NSColorList.o"
"$cc" "${compile[@]}" -c "$root/src/NSApplication.m" -o "$out/NSApplication.o"
"$cc" "${compile[@]}" -c "$root/src/NSScreen.m" -o "$out/NSScreen.o"
"$cc" "${compile[@]}" -c "$root/src/NSPanel.m" -o "$out/NSPanel.o"
# The staged UniformTypeIdentifiers header lacks nullability annotations;
# suppress its completeness warnings for this source compile.
"$cc" "${compile[@]}" -Wno-nullability-completeness -c "$root/src/NSSavePanel.m" -o "$out/NSSavePanel.o"
"$cc" "${compile[@]}" -c "$root/src/NSOpenPanel.m" -o "$out/NSOpenPanel.o"
"$cc" "${compile[@]}" -c "$root/src/NSClipView.m" -o "$out/NSClipView.o"
"$cc" "${compile[@]}" -c "$root/src/NSProgressIndicator.m" -o "$out/NSProgressIndicator.o"
"$cc" "${compile[@]}" -c "$root/src/NSPathControl.m" -o "$out/NSPathControl.o"
"$cc" "${compile[@]}" -c "$root/src/NSTabView.m" -o "$out/NSTabView.o"
"$cc" "${compile[@]}" -c "$root/src/NSCursor.m" -o "$out/NSCursor.o"
"$cc" "${compile[@]}" -c "$root/src/NSWindowController.m" -o "$out/NSWindowController.o"
"$cc" "${compile[@]}" -c "$root/src/NSPopover.m" -o "$out/NSPopover.o"
"$cc" "${compile[@]}" -c "$root/src/NSStepper.m" -o "$out/NSStepper.o"
"$cc" "${compile[@]}" -c "$root/src/NSLevelIndicator.m" -o "$out/NSLevelIndicator.o"
"$cc" "${compile[@]}" -c "$root/src/NSStatusItem.m" -o "$out/NSStatusItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSStatusBar.m" -o "$out/NSStatusBar.o"
"$cc" "${compile[@]}" -c "$root/src/NSStatusBarButton.m" -o "$out/NSStatusBarButton.o"
"$cc" "${compile[@]}" -c "$root/src/NSGridView.m" -o "$out/NSGridView.o"
"$cc" "${compile[@]}" -c "$root/src/NSStackView.m" -o "$out/NSStackView.o"
"$cc" "${compile[@]}" -c "$root/src/NSRulerView.m" -o "$out/NSRulerView.o"
"$cc" "${compile[@]}" -c "$root/src/NSRulerMarker.m" -o "$out/NSRulerMarker.o"
"$cc" "${compile[@]}" -c "$root/src/NSAnimation.m" -o "$out/NSAnimation.o"
"$cc" "${compile[@]}" -c "$root/src/NSColorPanel.m" -o "$out/NSColorPanel.o"
"$cc" "${compile[@]}" -c "$root/src/NSFontPanel.m" -o "$out/NSFontPanel.o"
"$cc" "${compile[@]}" -c "$root/src/NSFontManager.m" -o "$out/NSFontManager.o"
"$cc" "${compile[@]}" -c "$root/src/NSViewAnimation.m" -o "$out/NSViewAnimation.o"
"$cc" "${compile[@]}" -c "$root/src/NSNib.m" -o "$out/NSNib.o"
"$cc" "${compile[@]}" -c "$root/src/NSStoryboard.m" -o "$out/NSStoryboard.o"
"$cc" "${compile[@]}" -c "$root/src/NSTrackingArea.m" -o "$out/NSTrackingArea.o"
"$cc" "${compile[@]}" -c "$root/src/NSSpellChecker.m" -o "$out/NSSpellChecker.o"
"$cc" "${compile[@]}" -c "$root/src/NSPersistentDocument.m" -o "$out/NSPersistentDocument.o"
"$cc" "${compile[@]}" -c "$root/src/NSPathComponentCell.m" -o "$out/NSPathComponentCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSSharingService.m" -o "$out/NSSharingService.o"
"$cc" "${compile[@]}" -c "$root/src/NSSharingServicePicker.m" -o "$out/NSSharingServicePicker.o"
"$cc" "${compile[@]}" -c "$root/src/NSSharingServicePickerToolbarItem.m" -o "$out/NSSharingServicePickerToolbarItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSDocumentController.m" -o "$out/NSDocumentController.o"
"$cc" "${compile[@]}" -c "$root/src/NSDocument.m" -o "$out/NSDocument.o"
"$cc" "${compile[@]}" -c "$root/src/NSPageLayout.m" -o "$out/NSPageLayout.o"
"$cc" "${compile[@]}" -c "$root/src/NSPrintOperation.m" -o "$out/NSPrintOperation.o"
"$cc" "${compile[@]}" -c "$root/src/NSCollectionView.m" -o "$out/NSCollectionView.o"
"$cc" "${compile[@]}" -c "$root/src/NSPageController.m" -o "$out/NSPageController.o"
"$cc" "${compile[@]}" -c "$root/src/NSViewController.m" -o "$out/NSViewController.o"
"$cc" "${compile[@]}" -c "$root/src/NSDesktopConstants.m" -o "$out/NSDesktopConstants.o"
"$cc" "${compile[@]}" -c "$root/src/NSDesktopCompatibility.m" -o "$out/NSDesktopCompatibility.o"
"$cc" "${compile[@]}" -c "$root/src/NSGraphics.m" -o "$out/NSGraphics.o"
"$cc" "${compile[@]}" -c "$root/src/NSAccessibility.m" -o "$out/NSAccessibility.o"
"$cc" "${compile[@]}" -c "$root/src/NSAccessibilityElement.m" -o "$out/NSAccessibilityElement.o"
"$cc" "${compile[@]}" -c "$root/src/NSAccessibilityView.m" -o "$out/NSAccessibilityView.o"
"$cc" "${compile[@]}" -c "$root/src/NSControl.m" -o "$out/NSControl.o"
"$cc" "${compile[@]}" -c "$root/src/NSTableView.m" -o "$out/NSTableView.o"
"$cc" "${compile[@]}" -c "$root/src/NSOutlineView.m" -o "$out/NSOutlineView.o"
"$cc" "${compile[@]}" -c "$root/src/NSButton.m" -o "$out/NSButton.o"
"$cc" "${compile[@]}" -c "$root/src/NSButtonCell.m" -o "$out/NSButtonCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSMenu.m" -o "$out/NSMenu.o"
"$cc" "${compile[@]}" -c "$root/src/NSMenuItem.m" -o "$out/NSMenuItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSAlert.m" -o "$out/NSAlert.o"
"$cc" "${compile[@]}" -c "$root/src/NSMenuToolbarItem.m" -o "$out/NSMenuToolbarItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSSearchToolbarItem.m" -o "$out/NSSearchToolbarItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSTableColumn.m" -o "$out/NSTableColumn.o"
"$cc" "${compile[@]}" -c "$root/src/NSTabViewItem.m" -o "$out/NSTabViewItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSSegmentedControl.m" -o "$out/NSSegmentedControl.o"
"$cc" "${compile[@]}" -c "$root/src/NSVisualEffectView.m" -o "$out/NSVisualEffectView.o"
"$cc" "${compile[@]}" -c "$root/src/NSGlassEffectView.m" -o "$out/NSGlassEffectView.o"
"$cc" "${compile[@]}" -c "$root/src/NSViewCornerConfiguration.m" -o "$out/NSViewCornerConfiguration.o"
"$cc" "${compile[@]}" -c "$root/src/NSGlassEffectContainerView.m" -o "$out/NSGlassEffectContainerView.o"
"$cc" "${compile[@]}" -c "$root/src/NSBackgroundExtensionView.m" -o "$out/NSBackgroundExtensionView.o"
"$cc" "${compile[@]}" -c "$root/src/NSDrawer.m" -o "$out/NSDrawer.o"
"$cc" "${compile[@]}" -c "$root/src/NSSound.m" -o "$out/NSSound.o"
"$cc" "${compile[@]}" -c "$root/src/NSHelpManager.m" -o "$out/NSHelpManager.o"
"$cc" "${compile[@]}" -c "$root/src/NSForm.m" -o "$out/NSForm.o"
"$cc" "${compile[@]}" -c "$root/src/NSMatrix.m" -o "$out/NSMatrix.o"
"$cc" "${compile[@]}" -c "$root/src/NSBrowserCell.m" -o "$out/NSBrowserCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSMenuView.m" -o "$out/NSMenuView.o"
"$cc" "${compile[@]}" -c "$root/src/NSTableCellView.m" -o "$out/NSTableCellView.o"
"$cc" "${compile[@]}" -c "$root/src/NSPopUpButton.m" -o "$out/NSPopUpButton.o"
"$cc" "${compile[@]}" -c "$root/src/NSTableRowView.m" -o "$out/NSTableRowView.o"
"$cc" "${compile[@]}" -c "$root/src/NSCell.m" -o "$out/NSCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSActionCell.m" -o "$out/NSActionCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSTextFieldCell.m" -o "$out/NSTextFieldCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSTableHeaderCell.m" -o "$out/NSTableHeaderCell.o"
"$cc" "${compile[@]}" -c "$root/src/NSPasteboard.m" -o "$out/NSPasteboard.o"
"$cc" "${compile[@]}" -c "$root/src/NSSplitViewItem.m" -o "$out/NSSplitViewItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSSplitViewController.m" -o "$out/NSSplitViewController.o"
"$cc" "${compile[@]}" -c "$root/src/NSSplitView.m" -o "$out/NSSplitView.o"
"$cc" "${compile[@]}" -c "$root/src/NSTabViewController.m" -o "$out/NSTabViewController.o"
"$cc" "${compile[@]}" -c "$root/src/NSDraggingImageComponent.m" -o "$out/NSDraggingImageComponent.o"
"$cc" "${compile[@]}" -c "$root/src/NSDraggingItem.m" -o "$out/NSDraggingItem.o"
"$cc" "${compile[@]}" -c "$root/src/NSDraggingInfo.m" -o "$out/NSDraggingInfo.o"
"$cc" "${compile[@]}" -c "$root/src/NSViewDragging.m" -o "$out/NSViewDragging.o"
"$cc" "${compile[@]}" -c "$root/src/NSText.m" -o "$out/NSText.o"
"$cc" "${compile[@]}" -c "$root/src/NSTextView.m" -o "$out/NSTextView.o"
"$cc" "${compile[@]}" -c "$root/src/NSTextContainer.m" -o "$out/NSTextContainer.o"
"$cc" "${compile[@]}" -c "$root/src/NSLayoutManager.m" -o "$out/NSLayoutManager.o"
"$cc" "${compile[@]}" -c "$root/src/NSWorkspace.m" -o "$out/NSWorkspace.o"
"$cc" "${compile[@]}" -c "$root/src/NSRunningApplication.m" -o "$out/NSRunningApplication.o"
"$cc" "${compile[@]}" -c "$root/src/NSAffineTransformAdditions.m" -o "$out/NSAffineTransformAdditions.o"
"$cc" "${compile[@]}" -c "$root/src/NSBrowser.m" -o "$out/NSBrowser.o"
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/NSImage.m" -o "$out/NSImage.o"
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/NSImageView.m" -o "$out/NSImageView.o"
"$cc" "${compile[@]}" -c "$root/src/NSBox.m" -o "$out/NSBox.o"
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/NSColorSpace.m" -o "$out/NSColorSpace.o"
"$cc" "${compile[@]}" -c "$root/src/NSColorWell.m" -o "$out/NSColorWell.o"
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/NSBezierPath.m" -o "$out/NSBezierPath.o"
"$cc" "${compile[@]}" -c "$root/src/NSSlider.m" -o "$out/NSSlider.o"
"$cc" "${compile[@]}" -c "$root/src/NSTextField.m" -o "$out/NSTextField.o"
"$cc" "${compile[@]}" -c "$root/src/NSComboBox.m" -o "$out/NSComboBox.o"
"$cc" "${compile[@]}" -c "$root/src/NSSearchField.m" -o "$out/NSSearchField.o"
"$cc" "${compile[@]}" -c "$root/src/NSPrintInfo.m" -o "$out/NSPrintInfo.o"
"$cc" "${compile[@]}" -c "$root/src/NSTextFieldInput.m" -o "$out/NSTextFieldInput.o"
"$cc" "${compile[@]}" -c "$root/src/NSScrollView.m" -o "$out/NSScrollView.o"
"$cc" "${compile[@]}" -c "$root/src/NSScroller.m" -o "$out/NSScroller.o"
"$cc" "${compile[@]}" -c "$root/src/NSToolbar.m" -o "$out/NSToolbar.o"
"$cc" "${compile[@]}" -c "$root/src/window/window_events.m" -o "$out/window_events.o"
"$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/window/view_render.m" -o "$out/view_render.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/window_backend.c" -o "$out/window_backend.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/drag_state.c" -o "$out/drag_state.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/NSPasteboardService.c" \
    -o "$out/NSPasteboardService.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/responder_transition.c" -o "$out/responder_transition.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/key_dispatch.c" -o "$out/key_dispatch.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/event_router.c" -o "$out/event_router.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/event_geometry.c" -o "$out/event_geometry.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/view_draw.c" -o "$out/view_draw.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/view_coordinates.c" -o "$out/view_coordinates.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/window_geometry.c" -o "$out/window_geometry.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/window/window_transport.c" -o "$out/window_transport.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    -c "$root/src/window/ws_window_backend.c" -o "$out/ws_window_backend.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    -c "$root/src/window/ws_transport.c" -o "$out/ws_transport.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -I"$PEAROS_ROOT/third_party/pearOS-WindowServer/include" \
    -c "$root/src/window/bitmap_draw.c" -o "$out/bitmap_draw.o"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -I"$skylight/Headers" \
    -c "$root/src/window/skylight_backend.c" -o "$out/skylight_backend.o"
batch21_sources=(
    NSAppearance NSImageRep NSCIImageRep NSBitmapGraphicsContext
    NSGestureRecognizer
    NSCollectionViewLayout NSCollectionViewGridLayout NSCollectionViewItem
    NSCollectionViewUpdateItem
    NSController NSObjectController NSArrayController NSDictionaryController
    NSDictionaryControllerKeyValuePair NSUserDefaultsController
    NSTouchBar NSTouchBarItem NSButtonTouchBarItem NSButtonGroupTouchBarItem
    NSCandidateListTouchBarItem NSCustomTouchBarItem NSGroupTouchBarItem
    NSPickerTouchBarItem NSPopoverTouchBarItem NSSliderTouchBarItem
    NSColorPickerTouchBarItem NSSharingServicePickerTouchBarItem
    NSOtherItemsProxyTouchBarItem
    NSTokenField NSTokenFieldCell NSTokenTextView NSTokenAttachment
    NSTokenAttachmentCell NSSecureTextField NSSecureTextFieldCell
    NSSearchFieldCell
    NSRuleEditor NSRuleEditorButtonCell NSRuleEditorPopupButton
    NSRuleEditorViewSliceRow NSPredicateEditor NSPredicateEditorRowTemplate
    NSOpenGLView NSOpenGLContext NSOpenGLPixelFormat NSOpenGLPixelBuffer
    NSOpenGLLayer
    NSHapticFeedbackManager NSAlignmentFeedbackFilter
    NSInputAlignmentController NSInputAlignmentFilter NSInputAlignmentGuide
    NSInputAlignmentItem NSInputAlignmentMatch
    NSTextCheckingController NSTextInputContext
    NSColorPicker NSColorPickerSliders NSColorPopoverController
    NSColorSampler NSColorSwatchScrubberItemView NSColorScaleSlider
    NSColorScaleSliderCell
)
batch21_objects=()
for source in "${batch21_sources[@]}"; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/$source.m" -o "$out/$source.o"
    batch21_objects+=("$out/$source.o")
done
batch22_sources=(
    NSAccessibilityAXUIElementWrapper NSAccessibilityColorUtilities
    NSAccessibilityCustomAction NSAccessibilityCustomChooser
    NSAccessibilityCustomChooserItemResult
    NSAccessibilityCustomChooserSearchPredicate NSAccessibilityCustomRotor
    NSAccessibilityCustomRotorItemResult
    NSAccessibilityCustomRotorSearchParameters NSAccessibilityMockUIElement
    NSAccessibilityProxy NSAccessibilityRemoteUIElement
    NSAdaptiveAppearanceView NSApplicationExtensionItem
    NSApplicationExtensionSession NSApplicationSceneWorkspace
    NSBehindWindowVibrancyKillingView NSCloudKitShareProvider
    NSCloudSharingPanel NSComboBoxCell NSComboButton NSContentMaskingView
    NSCoordinateSpace NSDatePicker NSDatePickerCell NSDockTile
    NSDraggingSession NSFilePromiseProvider NSFilePromiseReceiver NSFloatRange
    NSFormCell NSGlassContainerView NSGlassMaterialProviderPocketWrapper
    NSGlassView NSGradient NSHitTestContext NSIBHelpConnector NSIBObjectData
    NSIBUserDefinedRuntimeAttributesConnector NSImageCell
    NSImageTextFieldCell NSInspectorBar NSInspectorBarItem NSKeyboardShortcut
    NSLabelView NSLayoutGuide NSMediaLibraryBrowserController NSMenuItemBadge
    NSMenuItemCell NSMenuItemViewer NSMenuTemplate NSMenuWindowManager
    NSNibAuxiliaryActionConnector NSNibExternalObjectEntry
    NSNibExternalObjectPlaceholder NSNibOutletCollectionConnector NSPasteControl
    NSPathCell NSPDFInfo NSPDFPanel NSPDFPanelAccessoryViewController
    NSPopUpButtonCell NSPreferences NSPreferencesModule NSPressureConfiguration
    NSPreviewRepresentingActivityItem NSPrinter NSPrintPanel NSRectSet NSScene
    NSSceneConfiguration NSSceneConnectionOptions NSSceneHostingController
    NSSceneHostingView NSSceneSession NSScrubber NSScrubberItemViews
    NSScrubberLayout NSSegmentedCell NSSelectionArray NSSeparatorToolbarItem
    NSServicesRolloverButtonCell NSSharingCollaborationModeRestriction
    NSSharingServiceItemProvider NSSpeechRecognizer NSSpeechSynthesizer
    NSSplitViewItemAccessoryViewController NSStatusBarButtonCell NSStepperCell
    NSStoryboardControllerPlaceholder NSStoryboardEmbedSegueTemplate
    NSStoryboardModalSegueTemplate NSStoryboardPopoverSegueTemplate
    NSStoryboardSegueTemplate NSStoryboardSheetSegueTemplate
    NSStoryboardShowSegueTemplate NSSwitch NSSystemInfoPanel NSTabBar
    NSTabBarItem NSTableHeaderView NSTableRow NSTableViewDiffableDataSource
    NSTableViewRowAction NSTableViewStyleData
)
batch22_objects=()
for source in "${batch22_sources[@]}"; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/$source.m" -o "$out/$source.o"
    batch22_objects+=("$out/$source.o")
done
batch23_sources=(
    NSAutoFillTextSuggestion NSClassSwapper NSCustomObject NSCustomResource
    NSCustomView NSFindIndicator NSFontCollection NSHelpAttachment
    NSImageKitViewTextAttachmentCell NSImageSymbolConfiguration
    NSImageViewTextAttachmentCell NSLevelIndicatorCell NSLinearGradientView
    NSMovieViewTextAttachmentCell
    NSMultiplePagePDFImageViewTextAttachmentCell NSMutableFontCollection
    NSPopoverAnimationController NSPopoverColorWell NSPopoverFrame
    NSProgressIndicatorConfiguration NSScrollAnimationHelper
    NSScrollEdgeEffectStyle NSScrollerImp NSScrollerImpPair NSScrollPocket
    NSSegmentedControlBezelConfiguration NSSegmentItem NSSliderAccessory
    NSSliderAccessoryBehavior NSTearOffTabWindow NSTextEncapsulation
    NSTextFinder NSTextPlaceholder NSTextPreview NSTextSelectionRect
    NSTextSmartReplyReceiver NSTextToken NSTextTokensController
    NSTitlebarAccessoryViewController NSTitlebarSeparatorView NSTitlebarView
    NSToolbarButton NSToolbarFlexibleSpaceItem NSToolbarItemBadge
    NSToolbarItemViewer NSToolbarSeparatorItem NSToolbarSpaceItem
    NSToolbarView NSToolTip NSToolTipManager NSToolTipPanel
    NSToolTipStringDrawingLayoutManager NSTouch NSTouchDevice
    NSTreeController NSTreeControllerTreeNode NSTreeNode
    NSUserInterfaceCompressionOptions NSViewDynamicToolTipManager
    NSViewTextAttachmentCell NSViewTextAttachmentCellHelper
    NSWindowActivationRequestOptions NSWindowRestorationArchive
    NSWindowRestorationArchivingOptions NSWindowRestorationOptions
    NSWindowScrollPocketElement NSWindowTab NSWindowTabGroup
    NSWindowTemplate NSWorkspaceAuthorization NSWorkspaceOpenConfiguration
    NSWritingToolsCoordinator NSWritingToolsCoordinatorAnimationParameters
    NSWritingToolsCoordinatorContext NSWritingToolsUnderlineView
)
batch23_objects=()
for source in "${batch23_sources[@]}"; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/$source.m" -o "$out/$source.o"
    batch23_objects+=("$out/$source.o")
done
batch24_sources=(
    NSAlertAction NSAlertController NSAnimationManager NSAppKitGeometryConversions
    NSATSUStyleObject NSAutounbinder NSBannerView NSBrowserColumnViewController
    NSBrowserTableView NSButtonAppearanceBasedVisualProvider NSButtonImageSource
    NSCalibratedRGBColor NSCapsuleCornerStyle NSCarbonMenuImpl NSCarbonWindow
    NSCatalogColor NSClipViewFocusProxy NSCollectionViewCompositionalLayout
    NSCollectionViewCompositionalLayoutConfiguration
    NSCollectionViewDiffableDataSource
    NSCollectionViewFlowLayoutInvalidationContext NSCollectionViewTransitionLayout
    NSColorGamut NSColorPanelPercentageFormatter NSColorSpaceColor NSComboBoxWindow
    NSConcentricCornerStyle NSCoreUIImageRep NSCornerStyle
    NSDocumentCustomConfirmationDialogSettings NSDocumentTitlebarController
    NSDragEventTracker NSDrawerFrame NSDrawerWindow NSEnvironmentSceneExtension
    NSEnvironmentSceneSpecification NSEventTracker NSFileActionsPopoverController
    NSFixedCornerStyle NSFocusStack NSForceClickMonitor NSFrameView NSFunctionRow
    NSFunctionRowBackgroundBlurView NSGlobalPreferenceTransition NSHMDDevice
    NSHMDDisplayLink NSHMDDisplayLinkInvocation NSHMDIOSurfaceDrawable
    NSHMDIOSurfaceSession NSHMDMetalSession NSHostedViewScene NSInputContext
    NSInputContextHistory NSInputFeedbackManager NSInputManager
    NSInputMethodUICandidateAccessibilityElement
    NSInputMethodUICandidateItemLayout NSInputMethodUICandidateLayoutTraits
    NSInputMethodUICandidateTouchBarItemController NSInputServer NSItemBadge
    NSKeyBindingManager NSLocalGlobalPreferenceTransition NSLocalOpenPanel
    NSLocalSavePanel NSLocalStatusItem NSLumaReadingView NSMouseTracker
    NSMoveHelper NSMovePanel NSMovie NSNavBannerButtonCell NSNavBannerView
    NSNavSharedServerController NSNavSplitView NSNextStepFrame NSObservableDefaults
    NSOcclusionDetectionView NSOsPDefaults NSPasteboardImageProperties NSPPDParse
    NSPrivacyIndicatorView NSProgressPanel NSRemoteFinderOpenPanel
    NSRemoteFinderSavePanel NSRemoteOpenPanel NSRemoteSavePanel
    NSSavePanelCustomAction NSScreenBackgroundView
    NSScrubberOutlineSelectionOverlayView
    NSScrubberRoundedSelectionBackgroundView NSServiceMaster
    NSServicesImportFromDevicePasteboardInfo NSServicesMenuHandler
    NSServicesMonitor NSSLSTransaction NSSpaceTouchBarItem
    NSStatusItemAuxiliaryHostingView NSStatusItemHost NSStatusItemHostingView
    NSStatusItemHostListener NSStepperTouchBarItem NSSubTextStorage NSSuggestionItem
    NSSurface NSSynchronizedDefaults NSTableViewCellProxy NSTextIndicatorOverlay
    NSTextInsertionIndicator NSTextTouchBarItemController
    NSTextViewCompletionController NSTextViewCompletionWindow NSThemeDocumentButton
    NSThemeFrame NSTintConfiguration NSTitledFrame
    NSTouchBarColorListPickerScrubberLayout NSTouchBarColorPickerViewController
    NSTouchBarControlStripGrabber NSTouchBarControlStripPlatter
    NSTouchBarCustomizableConfiguration NSTouchBarFinder
    NSTouchBarInputMethodCandidate NSTouchBarInputMethodCandidateList
    NSTouchBarItemAttributes NSTouchBarItemContainerView NSTouchBarItemOverlay
    NSTouchBarItemOverlayOptions NSTouchBarItemTree
    NSTouchBarItemTreeBarProviderNode NSTouchBarItemTreeGroupItemNode
    NSTouchBarItemTreeItemNode NSTouchBarItemTreeNode NSTouchBarItemTreePosition
    NSTouchBarLayout NSTouchBarPressAndHoldTransposer NSTouchBarRangeBackdropView
    NSTouchBarRangeView NSTouchBarSliderPopoverTransposer
    NSTouchBarStandardPopoverTransposer NSTouchBarView NSTouchBarViewController
    NSUndoReplaceCharacters NSUndoSetAttributes NSUndoTextOperation NSUndoTyping
    NSUserInterfaceTheme NSViewControllerPresentationAnimatorObject
    NSViewControllerPushTransition NSViewFocusProxy NSViewHost NSViewHostingTraits
    NSViewLayoutRegion NSWindowAuxiliary NSWindowFocusProxy
    NSWindowSnappingPrefsViewController
)
batch24_objects=()
for source in "${batch24_sources[@]}"; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/$source.m" -o "$out/$source.o"
    batch24_objects+=("$out/$source.o")
done
batch25_sources=(
    NS1DVelocityFilter NS2DVelocityFilter NSBindingSelectionMarker
    NSBorderlessLayerTreeProjectionWindow NSBrowserColumnsContainerView
    NSBrowserColumnView NSBrowserScrollView NSBrowserTableColumnViewController
    NSCandidateBarCompositeCandidate NSCGEventBuffer NSCGSContext
    NSCloudSharingParticipantDetails NSCollectionLayoutAnchor
    NSCollectionLayoutBoundarySupplementaryItem NSCollectionLayoutDecorationItem
    NSCollectionLayoutDimension NSCollectionLayoutEdgeSpacing
    NSCollectionLayoutGroup NSCollectionLayoutItem NSCollectionLayoutSection
    NSCollectionLayoutSize NSCollectionLayoutSpacing
    NSCollectionLayoutSupplementaryItem NSConcretePrintOperation
    NSConstraintBasedLayoutHostingView NSDatePickerCalendarOverlay
    NSDatePickerCellSubfield NSDatePickerFieldElementData NSDisplayOperationStack
    NSFontPanelColorWellVisualProvider NSGlassEffectViewMaterialContext
    NSInputAlignmentControllerSession NSInputAlignmentGuidePrivate
    NSIntelligenceUIPlatterView NSKeyboardFocusClipView
    NSLocalizedIndexedCollation NSMenuContext NSMenuServicesView
    NSPersistentUIStorageServiceListener NSQuickAction NSQuickActionConfiguration
    NSQuickActionProvider NSQuickActionValidator NSRecentItemsMenuController
    NSScrollingMomentumCalculator NSScrollingPredominantAxisFilter
    NSScrollingRubberbandFilter NSScrollingScoreKeeper NSSecureTextView
    NSServiceEntry NSServiceFilter NSSharingService_Subsystem
    NSSliderTouchBarItemView NSSolarium NSSplitViewSplitter
    NSTabViewControllerSegmentedControlUIProvider NSTextFormattingViewController
    NSTextFormattingViewControllerComponent
    NSTextFormattingViewControllerComponentGroup
    NSTextFormattingViewControllerConfiguration
    NSTextFormattingViewControllerFormattingDescriptor
    NSTextFormattingViewControllerFormattingStyle NSTextPlaceholderAttachment
    NSThemeFullScreenButtonCell NSThemeWidget NSThemeWidgetCell
    NSToolbarClippedItemsIndicatorCell NSToolbarFlexibleSpace
    NSToolbarItemViewerLabelCellPopUpCell NSToolbarItemViewerLabelView
    NSToolbarPoofAnimator NSToolbarSeparator NSToolbarSpace NSTouchBarItemView
    NSUIHeartBeat NSViewLayoutFeedbackLoopDebugger NSWindowDesktopIconRectInfo
    NSWindowSharingSessionHostButton NSWindowTransformAnimation
    NSWTUIDirectionalLightEffectView NSWTUILightEffectPalette
    NSWTUIPonderingTextEffect NSWTUITextChunk NSWTUITextEffectID
    NSWTUITextEffectView NSWTUITextPreview NSWTUIView
    PearsDiffableDataSourceInternal PearsInspectorBarItemController
    SwiftNamedAppKitClasses
)
batch25_objects=()
for source in "${batch25_sources[@]}"; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/src/$source.m" -o "$out/$source.o"
    batch25_objects+=("$out/$source.o")
done
framework_objects=(
    "$out/NSResponder.o" "$out/NSEvent.o" "$out/NSView.o" "$out/NSWindow.o"
    "$out/NSGraphicsContext.o" "$out/NSGraphics.o" "$out/NSColor.o"
    "$out/NSApplication.o" "$out/NSScreen.o" "$out/NSPanel.o"
    "$out/NSSavePanel.o" "$out/NSOpenPanel.o" "$out/NSClipView.o"
    "$out/NSProgressIndicator.o" "$out/NSPathControl.o" "$out/NSTabView.o"
    "$out/NSCursor.o" "$out/NSWindowController.o" "$out/NSPopover.o"
    "$out/NSStepper.o" "$out/NSLevelIndicator.o" "$out/NSStatusItem.o"
    "$out/NSStatusBar.o" "$out/NSStatusBarButton.o"
    "$out/NSGridView.o" "$out/NSStackView.o" "$out/NSRulerView.o"
    "$out/NSRulerMarker.o"
    "$out/NSAnimation.o" "$out/NSColorPanel.o" "$out/NSFontPanel.o"
    "$out/NSFontManager.o" "$out/NSDocumentController.o"
    "$out/NSDocument.o" "$out/NSTextView.o" "$out/NSTextContainer.o"
    "$out/NSLayoutManager.o" "$out/NSButtonCell.o"
    "$out/NSViewAnimation.o" "$out/NSNib.o" "$out/NSStoryboard.o"
    "$out/NSTrackingArea.o" "$out/NSSpellChecker.o"
    "$out/NSPersistentDocument.o" "$out/NSPathComponentCell.o"
    "$out/NSSharingService.o" "$out/NSSharingServicePicker.o"
    "$out/NSSharingServicePickerToolbarItem.o"
    "$out/NSPageLayout.o" "$out/NSPrintOperation.o" "$out/NSCollectionView.o"
    "$out/NSPageController.o" "$out/NSViewController.o" "$out/NSDesktopConstants.o"
    "$out/NSDesktopCompatibility.o"
    "$out/NSAccessibility.o" "$out/NSAccessibilityElement.o"
    "$out/NSAccessibilityView.o" "$out/NSControl.o"
    "$out/NSTableView.o" "$out/NSOutlineView.o" "$out/NSSegmentedControl.o"
    "$out/NSVisualEffectView.o" "$out/NSTableCellView.o" "$out/NSTableRowView.o"
    "$out/NSGlassEffectView.o" "$out/NSGlassEffectContainerView.o"
    "$out/NSViewCornerConfiguration.o"
    "$out/NSBackgroundExtensionView.o"
    "$out/NSDrawer.o" "$out/NSSound.o" "$out/NSHelpManager.o"
    "$out/NSForm.o" "$out/NSMatrix.o"
    "$out/NSBrowserCell.o" "$out/NSMenuView.o"
    "$out/NSPopUpButton.o" "$out/NSCell.o" "$out/NSActionCell.o"
    "$out/NSTextFieldCell.o" "$out/NSTableHeaderCell.o" "$out/NSPasteboard.o"
    "$out/NSPasteboardService.o"
    "$out/NSSplitViewItem.o" "$out/NSSplitViewController.o" "$out/NSSplitView.o"
    "$out/NSTabViewController.o" "$out/NSDraggingImageComponent.o"
    "$out/NSDraggingItem.o" "$out/NSDraggingInfo.o" "$out/NSViewDragging.o"
    "$out/NSText.o" "$out/NSWorkspace.o"
    "$out/NSRunningApplication.o" "$out/NSAffineTransformAdditions.o"
    "$out/NSBrowser.o" "$out/NSButton.o" "$out/NSMenu.o" "$out/NSMenuItem.o"
    "$out/NSAlert.o" "$out/NSMenuToolbarItem.o" "$out/NSSearchToolbarItem.o"
    "$out/NSTableColumn.o" "$out/NSTabViewItem.o" "$out/NSImage.o"
    "$out/NSImageView.o" "$out/NSBox.o" "$out/NSColorList.o"
    "$out/NSColorSpace.o" "$out/NSColorWell.o"
    "$out/NSBezierPath.o" "$out/NSSlider.o" "$out/NSTextField.o"
    "$out/NSComboBox.o" "$out/NSSearchField.o" "$out/NSPrintInfo.o"
    "$out/NSTextFieldInput.o" "$out/NSScrollView.o" "$out/NSScroller.o"
    "$out/NSToolbar.o"
    "${batch21_objects[@]}"
    "${batch22_objects[@]}"
    "${batch23_objects[@]}"
    "${batch24_objects[@]}"
    "${batch25_objects[@]}"
    "$out/window_events.o" "$out/window_chrome.o"
)
"$ld" "${link[@]}" -dylib -install_name /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \
    -compatibility_version 45.0.0 -current_version 2685.70.102 \
    -reexport_framework UIFoundation "${collectionviewcore_link[@]}" \
        "${framework_objects[@]}" \
    "$out/window_backend.o" "$out/responder_transition.o" "$out/key_dispatch.o" "$out/event_router.o" "$out/window_transport.o" "$out/ws_window_backend.o" "$out/ws_transport.o" "$out/drag_state.o" \
    "$out/event_geometry.o" "$out/window_geometry.o" "$out/bitmap_draw.o" "$out/view_draw.o" "$out/view_coordinates.o" "$out/view_render.o" "$out/skylight_backend.o" "$skylight/SkyLight" "$stage/System/Library/Frameworks/UniformTypeIdentifiers.framework/UniformTypeIdentifiers" "$stage/usr/lib/libCoreGraphics.dylib" "$stage/usr/lib/libCoreText.dylib" "$stage/usr/lib/libCoreFoundation.dylib" -o "$binary"
"$host_cc" -std=c11 -O2 -Wall -Wextra -Werror \
    "$root/tools/macho-loadcmd-fix.c" -o "$out/macho-loadcmd-fix"
"$out/macho-loadcmd-fix" "$binary" \
    /System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation
if [[ -f "$collectionviewcore" ]]; then
    "$out/macho-loadcmd-fix" "$binary" \
        /System/Library/PrivateFrameworks/CollectionViewCore.framework/Versions/A/CollectionViewCore
fi
"$cc" "${compile[@]}" -c "$root/tests/responder.m" -o "$out/responder.o"
"$ld" "${link[@]}" "$out/responder.o" "$binary" \
    -o "$out/pears-responder"
"$cc" "${compile[@]}" -c "$root/tests/nsview_display.m" -o "$out/nsview_display.o"
"$ld" "${link[@]}" "$out/nsview_display.o" "$binary" \
    -o "$out/pears-view-display"
"$cc" "${compile[@]}" -c "$root/tests/nsview_coordinates.m" -o "$out/nsview_coordinates.o"
"$ld" "${link[@]}" "$out/nsview_coordinates.o" "$binary" \
    -o "$out/pears-view-coordinates"
"$cc" "${compile[@]}" -c "$root/tests/nsview_autoresizing.m" -o "$out/nsview_autoresizing.o"
"$ld" "${link[@]}" "$out/nsview_autoresizing.o" "$binary" \
    -o "$out/pears-view-autoresizing"
"$cc" "${compile[@]}" -c "$root/tests/nsview_keyview.m" -o "$out/nsview_keyview.o"
"$ld" "${link[@]}" "$out/nsview_keyview.o" "$binary" \
    -o "$out/pears-view-keyview"
"$cc" "${compile[@]}" -c "$root/tests/nscolor.m" -o "$out/nscolor.o"
"$ld" "${link[@]}" "$out/nscolor.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" \
    -o "$out/pears-nscolor"
"$cc" "${compile[@]}" -c "$root/tests/uifoundation_font_lookup.m" -o "$out/uifoundation_font_lookup.o"
"$ld" "${link[@]}" "$out/uifoundation_font_lookup.o" "$binary" \
    -o "$out/pears-uifoundation-font-lookup"
bash "$root/scripts/verify-uifoundation-reexport.sh" "$binary" "$out/pears-uifoundation-font-lookup"
if [[ -f "$collectionviewcore" ]]; then
    "$cc" "${compile[@]}" -c "$root/tests/collectionviewcore_reexport.m" -o "$out/collectionviewcore_reexport.o"
    "$ld" "${link[@]}" "$out/collectionviewcore_reexport.o" "$binary" \
        -o "$out/pears-collectionviewcore-reexport"
    bash "$root/scripts/verify-collectionviewcore-reexport.sh" "$binary" \
        "$out/pears-collectionviewcore-reexport" "$collectionviewcore"
else
    bash "$root/scripts/verify-collectionviewcore-reexport.sh" "$binary" \
        "$out/pears-uifoundation-font-lookup" "$collectionviewcore"
fi
"$cc" "${compile[@]}" -c "$root/tests/accessibility_roles.m" -o "$out/accessibility_roles.o"
"$ld" "${link[@]}" "$out/accessibility_roles.o" "$binary" \
    -o "$out/pears-accessibility-roles"
symbols=$("$nm" --defined-only "$binary")
grep -Fq '_NSAccessibilityGroupRole' <<< "$symbols"
grep -Fq '_NSAccessibilityImageRole' <<< "$symbols"
"$objdump" --macho --dylibs-used "$out/pears-accessibility-roles" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/accessibility_element.m" -o "$out/accessibility_element.o"
"$ld" "${link[@]}" "$out/accessibility_element.o" "$binary" \
    -o "$out/pears-accessibility-element"
"$objdump" --macho --dylibs-used "$out/pears-accessibility-element" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/screen.m" -o "$out/screen.o"
"$ld" "${link[@]}" "$out/screen.o" "$binary" -o "$out/pears-screen"
"$objdump" --macho --dylibs-used "$out/pears-screen" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nspanel.m" -o "$out/nspanel.o"
"$ld" "${link[@]}" "$out/nspanel.o" "$binary" -o "$out/pears-panel"
"$objdump" --macho --dylibs-used "$out/pears-panel" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/view_controller.m" -o "$out/view_controller.o"
"$ld" "${link[@]}" "$out/view_controller.o" "$binary" -o "$out/pears-view-controller"
"$objdump" --macho --dylibs-used "$out/pears-view-controller" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/desktop_constants.m" -o "$out/desktop_constants.o"
"$ld" "${link[@]}" "$out/desktop_constants.o" "$binary" \
    -o "$out/pears-desktop-constants"
symbols=$("$nm" --defined-only "$binary")
grep -Fq '_NSFontWeightRegular' <<< "$symbols"
grep -Fq '_NSFontWeightMedium' <<< "$symbols"
grep -Fq '_NSFontWeightSemibold' <<< "$symbols"
grep -Fq '_NSPasteboardTypeFileURL' <<< "$symbols"
grep -Fq '_NSPasteboardURLReadingFileURLsOnlyKey' <<< "$symbols"
grep -Fq '_NSToolbarFlexibleSpaceItemIdentifier' <<< "$symbols"
grep -Fq '_NSToolbarSpaceItemIdentifier' <<< "$symbols"
grep -Fq '_NSRectFillUsingOperation' <<< "$symbols"
"$objdump" --macho --dylibs-used "$out/pears-desktop-constants" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/controls.m" -o "$out/controls.o"
"$ld" "${link[@]}" "$out/controls.o" "$binary" -o "$out/pears-controls"
"$objdump" --macho --dylibs-used "$out/pears-controls" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/menu.m" -o "$out/menu.o"
"$ld" "${link[@]}" "$out/menu.o" "$binary" -o "$out/pears-menu"
"$objdump" --macho --dylibs-used "$out/pears-menu" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsalert.m" -o "$out/nsalert.o"
"$ld" "${link[@]}" "$out/nsalert.o" "$binary" -o "$out/pears-nsalert"
"$objdump" --macho --dylibs-used "$out/pears-nsalert" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/image_surface.m" -o "$out/image_surface.o"
"$ld" "${link[@]}" "$out/image_surface.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-image-surface"
"$objdump" --macho --dylibs-used "$out/pears-image-surface" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsimageview.m" -o "$out/nsimageview.o"
"$ld" "${link[@]}" "$out/nsimageview.o" "$binary" -o "$out/pears-nsimageview"
"$objdump" --macho --dylibs-used "$out/pears-nsimageview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsbox.m" -o "$out/nsbox.o"
"$ld" "${link[@]}" "$out/nsbox.o" "$binary" -o "$out/pears-nsbox"
"$objdump" --macho --dylibs-used "$out/pears-nsbox" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nscolorspace.m" -o "$out/nscolorspace.o"
"$ld" "${link[@]}" "$out/nscolorspace.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-nscolorspace"
"$objdump" --macho --dylibs-used "$out/pears-nscolorspace" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nscolorlist.m" -o "$out/nscolorlist.o"
"$ld" "${link[@]}" "$out/nscolorlist.o" "$binary" -o "$out/pears-nscolorlist"
"$objdump" --macho --dylibs-used "$out/pears-nscolorlist" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nscolorwell.m" -o "$out/nscolorwell.o"
"$ld" "${link[@]}" "$out/nscolorwell.o" "$binary" -o "$out/pears-nscolorwell"
"$objdump" --macho --dylibs-used "$out/pears-nscolorwell" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/bezier_path.m" -o "$out/bezier_path.o"
"$ld" "${link[@]}" "$out/bezier_path.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-bezier-path"
"$objdump" --macho --dylibs-used "$out/pears-bezier-path" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsslider.m" -o "$out/nsslider.o"
"$ld" "${link[@]}" "$out/nsslider.o" "$binary" -o "$out/pears-nsslider"
"$objdump" --macho --dylibs-used "$out/pears-nsslider" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstextfield.m" -o "$out/nstextfield.o"
"$ld" "${link[@]}" "$out/nstextfield.o" "$binary" -o "$out/pears-nstextfield"
"$objdump" --macho --dylibs-used "$out/pears-nstextfield" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nssearchfield.m" -o "$out/nssearchfield.o"
"$ld" "${link[@]}" "$out/nssearchfield.o" "$binary" -o "$out/pears-nssearchfield"
"$objdump" --macho --dylibs-used "$out/pears-nssearchfield" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsscrollview.m" -o "$out/nsscrollview.o"
"$ld" "${link[@]}" "$out/nsscrollview.o" "$binary" -o "$out/pears-nsscrollview"
"$objdump" --macho --dylibs-used "$out/pears-nsscrollview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsscroller.m" -o "$out/nsscroller.o"
"$ld" "${link[@]}" "$out/nsscroller.o" "$binary" -o "$out/pears-nsscroller"
"$objdump" --macho --dylibs-used "$out/pears-nsscroller" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsapplication_events.m" -o "$out/nsapplication_events.o"
"$ld" "${link[@]}" "$out/nsapplication_events.o" "$binary" -o "$out/pears-nsapplication-events"
"$cc" "${compile[@]}" -c "$root/tests/nsapplication.m" -o "$out/nsapplication.o"
"$ld" "${link[@]}" "$out/nsapplication.o" "$binary" -o "$out/pears-nsapplication"
"$cc" "${compile[@]}" -c "$root/tests/nsevent.m" -o "$out/nsevent.o"
"$ld" "${link[@]}" "$out/nsevent.o" "$binary" -o "$out/pears-nsevent"
for fixture in nsmenuitem nsmenu-desktop-properties nscontrol_value_display nsbutton_disable_key_tracking; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" -o "$out/pears-$fixture"
done
"$cc" "${compile[@]}" -c "$root/tests/responder-no-beep.m" -o "$out/responder-no-beep.o"
"$ld" "${link[@]}" -export_dynamic "$out/responder-no-beep.o" "$binary" \
    -o "$out/pears-responder-no-beep"
"$cc" "${compile[@]}" -c "$root/tests/toolbar.m" -o "$out/toolbar.o"
"$ld" "${link[@]}" "$out/toolbar.o" "$binary" -o "$out/pears-toolbar"
"$objdump" --macho --dylibs-used "$out/pears-toolbar" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/toolbar-special-items.m" -o "$out/toolbar-special-items.o"
"$ld" "${link[@]}" "$out/toolbar-special-items.o" "$binary" \
    -o "$out/pears-toolbar-special-items"
"$objdump" --macho --dylibs-used "$out/pears-toolbar-special-items" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstablecolumn.m" -o "$out/nstablecolumn.o"
"$ld" "${link[@]}" "$out/nstablecolumn.o" "$binary" \
    -o "$out/pears-nstablecolumn"
"$objdump" --macho --dylibs-used "$out/pears-nstablecolumn" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstabviewitem.m" -o "$out/nstabviewitem.o"
"$ld" "${link[@]}" "$out/nstabviewitem.o" "$binary" \
    -o "$out/pears-nstabviewitem"
"$objdump" --macho --dylibs-used "$out/pears-nstabviewitem" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nssegmentedcontrol.m" -o "$out/nssegmentedcontrol.o"
"$ld" "${link[@]}" "$out/nssegmentedcontrol.o" "$binary" \
    -o "$out/pears-nssegmentedcontrol"
"$objdump" --macho --dylibs-used "$out/pears-nssegmentedcontrol" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsvisualeffectview.m" -o "$out/nsvisualeffectview.o"
"$ld" "${link[@]}" "$out/nsvisualeffectview.o" "$binary" \
    -o "$out/pears-nsvisualeffectview"
"$objdump" --macho --dylibs-used "$out/pears-nsvisualeffectview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstablecellview.m" -o "$out/nstablecellview.o"
"$ld" "${link[@]}" "$out/nstablecellview.o" "$binary" \
    -o "$out/pears-nstablecellview"
"$objdump" --macho --dylibs-used "$out/pears-nstablecellview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nspopupbutton.m" -o "$out/nspopupbutton.o"
"$ld" "${link[@]}" "$out/nspopupbutton.o" "$binary" \
    -o "$out/pears-nspopupbutton"
"$objdump" --macho --dylibs-used "$out/pears-nspopupbutton" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstablerowview.m" -o "$out/nstablerowview.o"
"$ld" "${link[@]}" "$out/nstablerowview.o" "$binary" \
    -o "$out/pears-nstablerowview"
"$objdump" --macho --dylibs-used "$out/pears-nstablerowview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstableheadercell.m" -o "$out/nstableheadercell.o"
"$ld" "${link[@]}" "$out/nstableheadercell.o" "$binary" \
    -o "$out/pears-nstableheadercell"
"$objdump" --macho --dylibs-used "$out/pears-nstableheadercell" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nspasteboard.m" -o "$out/nspasteboard.o"
"$ld" "${link[@]}" "$out/nspasteboard.o" "$binary" -o "$out/pears-nspasteboard"
"$objdump" --macho --dylibs-used "$out/pears-nspasteboard" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nssplitviewitem.m" -o "$out/nssplitviewitem.o"
"$ld" "${link[@]}" "$out/nssplitviewitem.o" "$binary" -o "$out/pears-nssplitviewitem"
"$objdump" --macho --dylibs-used "$out/pears-nssplitviewitem" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nssplitviewcontroller.m" -o "$out/nssplitviewcontroller.o"
"$ld" "${link[@]}" "$out/nssplitviewcontroller.o" "$binary" \
    -o "$out/pears-nssplitviewcontroller"
"$objdump" --macho --dylibs-used "$out/pears-nssplitviewcontroller" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nssplitview.m" -o "$out/nssplitview.o"
"$ld" "${link[@]}" "$out/nssplitview.o" "$binary" \
    -o "$out/pears-nssplitview"
"$objdump" --macho --dylibs-used "$out/pears-nssplitview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstabviewcontroller.m" -o "$out/nstabviewcontroller.o"
"$ld" "${link[@]}" "$out/nstabviewcontroller.o" "$binary" \
    -o "$out/pears-nstabviewcontroller"
"$objdump" --macho --dylibs-used "$out/pears-nstabviewcontroller" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsdraggingitem.m" -o "$out/nsdraggingitem.o"
"$ld" "${link[@]}" "$out/nsdraggingitem.o" "$binary" \
    -o "$out/pears-nsdraggingitem"
"$objdump" --macho --dylibs-used "$out/pears-nsdraggingitem" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsdraggingimagecomponent.m" -o "$out/nsdraggingimagecomponent.o"
"$ld" "${link[@]}" "$out/nsdraggingimagecomponent.o" "$binary" \
    -o "$out/pears-nsdraggingimagecomponent"
"$objdump" --macho --dylibs-used "$out/pears-nsdraggingimagecomponent" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstext.m" -o "$out/nstext.o"
"$ld" "${link[@]}" "$out/nstext.o" "$binary" -o "$out/pears-nstext"
"$objdump" --macho --dylibs-used "$out/pears-nstext" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsworkspace.m" -o "$out/nsworkspace.o"
"$ld" "${link[@]}" "$out/nsworkspace.o" "$binary" -o "$out/pears-nsworkspace"
"$objdump" --macho --dylibs-used "$out/pears-nsworkspace" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsbrowser.m" -o "$out/nsbrowser.o"
"$ld" "${link[@]}" "$out/nsbrowser.o" "$binary" -o "$out/pears-nsbrowser"
"$objdump" --macho --dylibs-used "$out/pears-nsbrowser" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsopenpanel.m" -o "$out/nsopenpanel.o"
"$ld" "${link[@]}" "$out/nsopenpanel.o" "$binary" -o "$out/pears-nsopenpanel"
# The staged UniformTypeIdentifiers header lacks nullability annotations;
# suppress its completeness warnings for this fixture compile.
"$cc" "${compile[@]}" -Wno-nullability-completeness -c "$root/tests/nssavepanel.m" -o "$out/nssavepanel.o"
"$ld" "${link[@]}" "$out/nssavepanel.o" "$binary" -o "$out/pears-nssavepanel"
"$objdump" --macho --dylibs-used "$out/pears-nsopenpanel" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsoutlineview.m" -o "$out/nsoutlineview.o"
"$ld" "${link[@]}" "$out/nsoutlineview.o" "$binary" -o "$out/pears-nsoutlineview"
"$objdump" --macho --dylibs-used "$out/pears-nsoutlineview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstableview_keyboard.m" -o "$out/nstableview_keyboard.o"
"$ld" "${link[@]}" "$out/nstableview_keyboard.o" "$binary" \
    -o "$out/pears-nstableview-keyboard"
"$objdump" --macho --dylibs-used "$out/pears-nstableview-keyboard" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nstableview.m" -o "$out/nstableview.o"
"$ld" "${link[@]}" "$out/nstableview.o" "$binary" \
    -o "$out/pears-nstableview"
"$objdump" --macho --dylibs-used "$out/pears-nstableview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsclipview.m" -o "$out/nsclipview.o"
"$ld" "${link[@]}" "$out/nsclipview.o" "$binary" -o "$out/pears-nsclipview"
"$cc" "${compile[@]}" -c "$root/tests/nsprogressindicator.m" -o "$out/nsprogressindicator.o"
"$ld" "${link[@]}" "$out/nsprogressindicator.o" "$binary" -o "$out/pears-nsprogressindicator"
"$cc" "${compile[@]}" -c "$root/tests/nspathcontrol.m" -o "$out/nspathcontrol.o"
"$ld" "${link[@]}" "$out/nspathcontrol.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-nspathcontrol"
"$cc" "${compile[@]}" -c "$root/tests/nstabview.m" -o "$out/nstabview.o"
"$ld" "${link[@]}" "$out/nstabview.o" "$binary" -o "$out/pears-nstabview"
"$cc" "${compile[@]}" -c "$root/tests/nscursor.m" -o "$out/nscursor.o"
"$ld" "${link[@]}" "$out/nscursor.o" "$binary" -o "$out/pears-nscursor"
"$cc" "${compile[@]}" -c "$root/tests/nswindowcontroller.m" -o "$out/nswindowcontroller.o"
"$ld" "${link[@]}" "$out/nswindowcontroller.o" "$binary" -o "$out/pears-nswindowcontroller"
"$cc" "${compile[@]}" -c "$root/tests/nspopover.m" -o "$out/nspopover.o"
"$ld" "${link[@]}" "$out/nspopover.o" "$binary" -o "$out/pears-nspopover"
"$cc" "${compile[@]}" -c "$root/tests/nsstepper.m" -o "$out/nsstepper.o"
"$ld" "${link[@]}" "$out/nsstepper.o" "$binary" -o "$out/pears-nsstepper"
"$cc" "${compile[@]}" -c "$root/tests/nslevelindicator.m" -o "$out/nslevelindicator.o"
"$ld" "${link[@]}" "$out/nslevelindicator.o" "$binary" -o "$out/pears-nslevelindicator"
"$cc" "${compile[@]}" -c "$root/tests/nsstatusitem.m" -o "$out/nsstatusitem.o"
"$ld" "${link[@]}" "$out/nsstatusitem.o" "$binary" -o "$out/pears-nsstatusitem"
"$cc" "${compile[@]}" -c "$root/tests/nsgridview.m" -o "$out/nsgridview.o"
"$ld" "${link[@]}" "$out/nsgridview.o" "$binary" -o "$out/pears-nsgridview"
"$cc" "${compile[@]}" -c "$root/tests/nsstackview.m" -o "$out/nsstackview.o"
"$ld" "${link[@]}" "$out/nsstackview.o" "$binary" -o "$out/pears-nsstackview"
"$cc" "${compile[@]}" -c "$root/tests/nsrulerview.m" -o "$out/nsrulerview.o"
"$ld" "${link[@]}" "$out/nsrulerview.o" "$binary" -o "$out/pears-nsrulerview"
"$cc" "${compile[@]}" -c "$root/tests/nsrulermarker.m" -o "$out/nsrulermarker.o"
"$ld" "${link[@]}" "$out/nsrulermarker.o" "$binary" \
    -o "$out/pears-nsrulermarker"
"$objdump" --macho --dylibs-used "$out/pears-nsrulermarker" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nsanimation.m" -o "$out/nsanimation.o"
"$ld" "${link[@]}" "$out/nsanimation.o" "$binary" -o "$out/pears-nsanimation"
"$cc" "${compile[@]}" -c "$root/tests/nsglasseffectview.m" -o "$out/nsglasseffectview.o"
"$ld" "${link[@]}" "$out/nsglasseffectview.o" "$binary" -o "$out/pears-nsglasseffectview"
"$cc" "${compile[@]}" -c "$root/tests/nsdrawer.m" -o "$out/nsdrawer.o"
"$ld" "${link[@]}" "$out/nsdrawer.o" "$binary" -o "$out/pears-nsdrawer"
"$cc" "${compile[@]}" -c "$root/tests/nssound.m" -o "$out/nssound.o"
"$ld" "${link[@]}" "$out/nssound.o" "$binary" -o "$out/pears-nssound"
"$cc" "${compile[@]}" -c "$root/tests/nshelpmanager.m" -o "$out/nshelpmanager.o"
"$ld" "${link[@]}" "$out/nshelpmanager.o" "$binary" -o "$out/pears-nshelpmanager"
"$cc" "${compile[@]}" -c "$root/tests/nsform.m" -o "$out/nsform.o"
"$ld" "${link[@]}" "$out/nsform.o" "$binary" -o "$out/pears-nsform"
"$cc" "${compile[@]}" -c "$root/tests/nsmatrix.m" -o "$out/nsmatrix.o"
"$ld" "${link[@]}" "$out/nsmatrix.o" "$binary" -o "$out/pears-nsmatrix"
"$cc" "${compile[@]}" -c "$root/tests/nsbrowsercell.m" -o "$out/nsbrowsercell.o"
"$ld" "${link[@]}" "$out/nsbrowsercell.o" "$binary" -o "$out/pears-nsbrowsercell"
"$cc" "${compile[@]}" -c "$root/tests/nsmenuview.m" -o "$out/nsmenuview.o"
"$ld" "${link[@]}" "$out/nsmenuview.o" "$binary" -o "$out/pears-nsmenuview"
"$cc" "${compile[@]}" -c "$root/tests/nsfont.m" -o "$out/nsfont.o"
"$ld" "${link[@]}" "$out/nsfont.o" "$binary" -o "$out/pears-nsfont"
"$cc" "${compile[@]}" -c "$root/tests/nsdocumentcontroller.m" -o "$out/nsdocumentcontroller.o"
"$ld" "${link[@]}" "$out/nsdocumentcontroller.o" "$binary" -o "$out/pears-nsdocumentcontroller"
"$cc" "${compile[@]}" -c "$root/tests/nsbackgroundextensionview.m" -o "$out/nsbackgroundextensionview.o"
"$ld" "${link[@]}" "$out/nsbackgroundextensionview.o" "$binary" \
    -o "$out/pears-nsbackgroundextensionview"
"$objdump" --macho --dylibs-used "$out/pears-nsbackgroundextensionview" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$cc" "${compile[@]}" -c "$root/tests/nscolorpanel.m" -o "$out/nscolorpanel.o"
"$ld" "${link[@]}" "$out/nscolorpanel.o" "$binary" -o "$out/pears-nscolorpanel"
"$cc" "${compile[@]}" -c "$root/tests/nsfontpanel.m" -o "$out/nsfontpanel.o"
"$ld" "${link[@]}" "$out/nsfontpanel.o" "$binary" -o "$out/pears-nsfontpanel"
"$cc" "${compile[@]}" -c "$root/tests/nspagelayout.m" -o "$out/nspagelayout.o"
"$ld" "${link[@]}" "$out/nspagelayout.o" "$binary" -o "$out/pears-nspagelayout"
"$cc" "${compile[@]}" -c "$root/tests/nsprintoperation.m" -o "$out/nsprintoperation.o"
"$ld" "${link[@]}" "$out/nsprintoperation.o" "$binary" -o "$out/pears-nsprintoperation"
"$cc" "${compile[@]}" -c "$root/tests/nscollectionview.m" -o "$out/nscollectionview.o"
"$ld" "${link[@]}" "$out/nscollectionview.o" "$binary" -o "$out/pears-nscollectionview"
"$cc" "${compile[@]}" -c "$root/tests/nspagecontroller.m" -o "$out/nspagecontroller.o"
"$ld" "${link[@]}" "$out/nspagecontroller.o" "$binary" -o "$out/pears-nspagecontroller"
"$cc" --target="x86_64-apple-macosx$target" -isysroot "$PEAROS_DARWIN_SDK" \
    -Wall -Wextra -Werror -c "$root/src/identity.c" -o "$out/identity.o"
"$cc" "${compile[@]}" -c "$root/tests/first-window.m" -o "$out/first-window.o"
"$ld" "${link[@]}" "$out/first-window.o" "$out/identity.o" "$binary" \
    "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-first-window"
"$cc" "${compile[@]}" -c "$root/tests/nswindow_sheet.m" -o "$out/nswindow_sheet.o"
"$ld" "${link[@]}" "$out/nswindow_sheet.o" "$binary" -o "$out/pears-nswindow-sheet"
"$objdump" --macho --dylibs-used "$out/pears-nswindow-sheet" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
"$objdump" --macho --dylibs-used "$out/pears-first-window" |
    grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
# Batch fixtures for the desktop, panel, control, and view behavior added on
# top of the responder baseline. They are linked against the exact framework
# built above; CoreGraphics is supplied for geometry/color fixtures.
for fixture in \
    nsalert_modal_sheet nsanimation_timing nsapplication_lifecycle_desktop \
    nsbezierpath_geometry nsbox_visual nsbrowser_path nsbutton_desktop \
    nscell_contract nsclipview_scroll nscollectionview_layout \
    nscolor_conversion nscolorlist_catalog nscolorspace_profile \
    nscolorwell_panel nscombobox_selection nsdocumentcontroller_order \
    nsdraggingitem_transport nsdrawer_state nsfontmanager_panel \
    nsform_layout nsgraphicscontext_state nshelpmanager_service \
    nsimage_bitmap nslevelindicator_tracking nsmatrix_interaction \
    nsmenu_keyequivalent_desktop nspagecontroller_transition \
    nspasteboard_types nspathcontrol_interaction nspopover_presentation \
    nspopupbutton_tracking nsprintinfo_bridge \
    nsprogressindicator_animation nsrulerview_native nssavepanel_service \
    nsscreen_regions nsscroller_overlay nssearchfield_behavior \
    nssegmentedcontrol_tracking nsslider_tracking nssound_state \
    nssplitview_collapse nsstackview_gravity nsstatusbar_layout \
    nsstepper_tracking nstablecolumn_cell nstablerowview_materials \
    nstabview_chrome nstextfield_editing nstoolbar_customization \
    nsview_layer_state nsvisualeffectview_glass nswindowcontroller_load \
    nswindow_desktop nsworkspace_desktop; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Second batch fixtures: desktop window/panel/view/menu/text/control surfaces.
for fixture in \
    nsanimation_progress_batch nsapp_workspace_batch nscolor_panels_batch \
    nscolor_profiles_batch nsglass_batch nsmenu_batch nsprint_alert_batch \
    nsruler_batch nssave_screen_batch nsscroll_batch nssplit_batch \
    nsstack_grid_batch nstable_batch nstext_input_batch nstextfield_batch \
    nstoolbar_batch nsview_batch nswindow_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Third batch fixtures: collection/paging, responders, events/graphics, images,
# fonts, controls, status bar, drag/pasteboard, browser, tabs, drawer/popover,
# sound/help, alert, and Bezier paths.
for fixture in \
    nsalert_batch2 nsbezierpath_batch nsbrowser_batch \
    nscollectionview_batch nsdrag_pasteboard_batch nsdrawer_popover_batch \
    nsevent_graphics_batch nsfont_batch nsimage_batch \
    nssearch_segmented_batch nsslider_stepper_batch nssound_help_batch \
    nsstatus_batch nstab_batch nsviewcontroller_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Fourth batch fixtures: lifecycle, tracking, graphics, dragging, nibs, and
# remaining drawing/color-format slices.
for fixture in \
    nsapplication_batch nsbezierpath_draw_batch nscolor_formats_batch \
    nsdocumentcontroller_batch nsevent_native_batch nsfont_traits_batch \
    nsgraphics_batch nsimage_catalog_batch nsprint_batch nstable_drag_batch \
    nsview_tracking_batch nswindow_nib_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Fifth batch fixtures: remaining glass/text/split/collection/workspace/color/
# menu/scroll/table/alert/image/ruler/font/application/sound slices.
for fixture in \
    nsalert_batch3 nsapplication_batch2 nscollectionview_batch2 \
    nscolor_batch3 nsfont_batch2 nsglass_batch2 nsimage_batch2 \
    nsmenu_batch2 nsruler_batch2 nsscroll_batch2 nssound_help_batch2 \
    nssplit_batch2 nstable_batch2 nstext_rtf_batch \
    nsworkspace_docs_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Sixth batch fixtures: ABI type fixes, animation/material/elasticity, and
# native service policy slices.
for fixture in \
    nsapplication_policy_batch nsfont_collection_batch nsglass_abi_types \
    nsgraphics_batch2 nsmenu_input_batch nspage_animation_batch \
    nsscreen_scroll_abi_types nsscroll_elastic_batch \
    nssplit_animation_batch nstable_material_batch \
    nswindow_animation_batch nsworkspace_running_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Seventh batch fixtures: multi-display, ICC/pickers, font collections,
# services, native layers/scrolling/printing/IME/menus/rulers/accessibility.
for fixture in \
    nsaccessibility_bridge_batch nsalert_print_native_batch \
    nsapplication_services_batch nscolor_icc_batch \
    nscolor_picker_batch nsfont_panel_batch nsimage_live_batch \
    nsmenu_native_batch nsruler_numeric_batch \
    nsscreen_multidisplay_batch nsscroll_native_batch nstable_live_batch \
    nstext_ime_batch nsview_window_layer_batch \
    nsworkspace_finder_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Eighth batch fixtures: remaining event, responder, small-control, panel,
# transition, constraint, drag, graphics, glass, and metadata slices.
for fixture in \
    nsanimation_drag_batch nscell_event_batch nsevent_eventref_batch \
    nsform_combo_batch nsglass_constraints_batch nsgraphics_color_batch \
    nspopover_drawer_batch nsresponder_touch_batch nssave_native_batch \
    nsscreen_menubar_batch nssmallcontrols_batch \
    nssound_colorspace_batch nsstack_constraints_batch \
    nsstatus_native_batch nstab_ui_batch; do
    "$cc" "${compile[@]}" -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" \
        "$stage/usr/lib/libCoreFoundation.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Ninth batch fixtures: suppression policy, animation context, and scroller
# repeat/tracking behavior.
for fixture in \
    nsalert_suppression_owner nsanimation_context nsscroller_tracking \
    nsviewcontroller_lifecycle nscollectionview_updates nsform_editing \
    finder_compatibility nsview_reparent_lifecycle \
    nsdocument nstextview nsbuttoncell \
    nsnib_connectors nspersistentdocument nssharing_crosslink \
    nsspellchecker nsstoryboard nstable_rowstate nstrackingarea \
    nsviewanimation nsalignment_geometry nsappearance nsarraycontroller \
    nsbitmapimagerep nscolorpicker nscolorsampler nscontroller \
    nsdictionarycontroller nsgesture_state nshaptic_alignment nsimagerep \
    nsobjectcontroller nsopengl_basics nspredicateeditor nsruleeditor \
    nssearchfieldcell nssecuretextfield nstextcheckingcontroller \
    nstextinputcontext nstokenfield nstouchbar nsuserdefaultscontroller \
    nswindow_appearance \
    nsaccessibility_custom nsapplicationextension nscloudsharing_surface \
    nscombobutton nscoordinategeometry nsdatepicker_cell nsdatepicker \
    nsdocktile nsdraggingsession nsfilepromise nsglassview_classes \
    nsgradient nsinspectorbar nskeyboardshortcut nslabelview nslayoutguide \
    nsmedialibrary nsmenuitembadge nsmenuitemcell nsmenutemplate \
    nsnib_storyboard_templates nspastecontrol nspdfinfo nspdfpanel \
    nspreferences nsprinter nsprintpanel nsscene nsscrubber \
    nssegmentedcell_behavior nsseparatortoolbar nsspeech_state \
    nssplitviewaccessory nssteppercell_behavior nsswitch nssysteminfopanel \
    nstabbar nstablediffable nstablerowaction \
    nscompression_options nsfontcollection nsimagesymbolconfig_basic \
    nslevelindicatorcell nsnibcustom_objects nsnibcustom_view \
    nspopoperextras nsprogressindicatorconfig nsscrollhelpers \
    nssegmentitem_state nsslideraccessory nstextattachmentcell \
    nstextattachmentcell_help nstextencapsulation nstextfinder \
    nstextfinder_indicator nstitlebar nstoolbarextras nstooltip nstouch \
    nstree_basic nswindowrestoration nswindowtab nswindowtabgroup \
    nsworkspaceconfig nswritingtools \
    nsalermanager nsbrowserinternals_layout nscollectionadvanced \
    nscolorclasses nseventhelpers nsframeclasses nsgeometryhelpers \
    nsinputclasses nslegacyassets nsmiscbatch24 nsmorecontrollers \
    nspanels_internal nspreftransitions nsserviceshelpers \
    nsstatushost_layout nssurfacehelpers nstextundo nstouchbarextras \
    nstouchbaritems_tree nstouchbarviews \
    nscollectionlayoutprivate nsdiffableinternal nspickerprivate \
    nsprivatemenu nspublicremaining nsquickactionprivate nsscrollingprivate \
    nsswiftnamedclasses nstextformattingprivate nstoolbarthemeprivate \
    nswindoweffectsprivate; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" \
        "$stage/usr/lib/libCoreFoundation.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Controls and documents acceptance fixtures: focus/accessibility, text layout
# and editing, document lifecycle/controllers, pasteboard, drag and promises.
for fixture in \
    keyboard_focus nsaccessibility_view nsbutton_state_behavior \
    nscontrol_editing nscontrols_range nsdocument_lifecycle \
    nsdocument_window_integration nsdocumentcontroller_ops \
    nsdragging_session nsfilepromise_transport nslayoutmanager \
    nsmatrix_form_browser nsmenu_keyboard_ops nsopen_save_panel_ops \
    nspasteboard_lifecycle nssecure_token_combo nstable_outline_editing \
    nstextfinder_input nstextview_editing; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" \
        "$stage/usr/lib/libCoreText.dylib" \
        "$stage/usr/lib/libCoreFoundation.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
# Compatibility acceptance fixtures: resources, appearance, localization,
# archive/image/theme surfaces, and desktop app symbol cross-links.
for fixture in \
    desktop_compat_symbols nsappearance_compat nscolor_dynamic_system \
    nsib_storyboard_archive nsimage_symbol_resource \
    nsimagesymbolconfiguration_compat nsimageview_symbol_appearance \
    nslocalizedindexedcollation_compat nsnib_archive_roundtrip \
    nstheme_colorlist_localization nsvisualeffect_appearance_material; do
    "$cc" "${compile[@]}" -Wno-literal-range -c "$root/tests/$fixture.m" -o "$out/$fixture.o"
    "$ld" "${link[@]}" "$out/$fixture.o" "$binary" \
        "$stage/usr/lib/libCoreGraphics.dylib" \
        "$stage/usr/lib/libCoreText.dylib" \
        "$stage/usr/lib/libCoreFoundation.dylib" -o "$out/pears-$fixture"
    "$objdump" --macho --dylibs-used "$out/pears-$fixture" |
        grep -Fq '/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit'
done
printf 'Standalone responder fixture: %s/pears-responder\n' "$out"
printf 'UIFoundation reexport fixture: %s/pears-uifoundation-font-lookup\n' "$out"
printf 'Accessibility role ABI fixture: %s/pears-accessibility-roles\n' "$out"
printf 'Accessibility element ABI fixture: %s/pears-accessibility-element\n' "$out"
printf 'Screen geometry fixture: %s/pears-screen\n' "$out"
printf 'Panel state fixture: %s/pears-panel\n' "$out"
printf 'View-controller fixture: %s/pears-view-controller\n' "$out"
printf 'Desktop constants fixture: %s/pears-desktop-constants\n' "$out"
printf 'Control fixture: %s/pears-controls\n' "$out"
printf 'Menu fixture: %s/pears-menu\n' "$out"
printf 'Image fixture: %s/pears-image-surface\n' "$out"
printf 'Image-view fixture: %s/pears-nsimageview\n' "$out"
printf 'Box fixture: %s/pears-nsbox\n' "$out"
printf 'Color-space fixture: %s/pears-nscolorspace\n' "$out"
printf 'Color-list fixture: %s/pears-nscolorlist\n' "$out"
printf 'Color-well fixture: %s/pears-nscolorwell\n' "$out"
printf 'Bezier-path fixture: %s/pears-bezier-path\n' "$out"
printf 'Slider fixture: %s/pears-nsslider\n' "$out"
printf 'Text-field fixture: %s/pears-nstextfield\n' "$out"
printf 'Search-field fixture: %s/pears-nssearchfield\n' "$out"
printf 'Scroll-view fixture: %s/pears-nsscrollview\n' "$out"
printf 'Scroller fixture: %s/pears-nsscroller\n' "$out"
printf 'Pasteboard fixture: %s/pears-nspasteboard\n' "$out"
printf 'Split-view item fixture: %s/pears-nssplitviewitem\n' "$out"
printf 'Split-view controller fixture: %s/pears-nssplitviewcontroller\n' "$out"
printf 'Split-view fixture: %s/pears-nssplitview\n' "$out"
printf 'Tab-view controller fixture: %s/pears-nstabviewcontroller\n' "$out"
printf 'Drag-item fixture: %s/pears-nsdraggingitem\n' "$out"
printf 'Drag-image-component fixture: %s/pears-nsdraggingimagecomponent\n' "$out"
printf 'Text fixture: %s/pears-nstext\n' "$out"
printf 'Workspace fixture: %s/pears-nsworkspace\n' "$out"
printf 'Browser fixture: %s/pears-nsbrowser\n' "$out"
printf 'Open-panel fixture: %s/pears-nsopenpanel\n' "$out"
printf 'Save-panel fixture: %s/pears-nssavepanel\n' "$out"
printf 'Window-sheet fixture: %s/pears-nswindow-sheet\n' "$out"
printf 'Outline-view fixture: %s/pears-nsoutlineview\n' "$out"
printf 'Table-view keyboard fixture: %s/pears-nstableview-keyboard\n' "$out"
printf 'Table-view fixture: %s/pears-nstableview\n' "$out"
printf 'Clip-view fixture: %s/pears-nsclipview\n' "$out"
printf 'Progress-indicator fixture: %s/pears-nsprogressindicator\n' "$out"
printf 'Path-control fixture: %s/pears-nspathcontrol\n' "$out"
printf 'Tab-view fixture: %s/pears-nstabview\n' "$out"
printf 'Cursor fixture: %s/pears-nscursor\n' "$out"
printf 'Window-controller fixture: %s/pears-nswindowcontroller\n' "$out"
printf 'Popover fixture: %s/pears-nspopover\n' "$out"
printf 'Stepper fixture: %s/pears-nsstepper\n' "$out"
printf 'Level-indicator fixture: %s/pears-nslevelindicator\n' "$out"
printf 'Status-item fixture: %s/pears-nsstatusitem\n' "$out"
printf 'Grid-view fixture: %s/pears-nsgridview\n' "$out"
printf 'Stack-view fixture: %s/pears-nsstackview\n' "$out"
printf 'Ruler-view fixture: %s/pears-nsrulerview\n' "$out"
printf 'Ruler-marker fixture: %s/pears-nsrulermarker\n' "$out"
printf 'Animation fixture: %s/pears-nsanimation\n' "$out"
printf 'Color-panel fixture: %s/pears-nscolorpanel\n' "$out"
printf 'Font-panel fixture: %s/pears-nsfontpanel\n' "$out"
printf 'Page-layout fixture: %s/pears-nspagelayout\n' "$out"
printf 'Print-operation fixture: %s/pears-nsprintoperation\n' "$out"
printf 'Collection-view fixture: %s/pears-nscollectionview\n' "$out"
printf 'Page-controller fixture: %s/pears-nspagecontroller\n' "$out"
printf 'Toolbar fixture: %s/pears-toolbar\n' "$out"
printf 'First-window acceptance fixture: %s/pears-first-window\n' "$out"
