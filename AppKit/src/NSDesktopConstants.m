// SPDX-License-Identifier: MIT
#import <AppKit/NSDesktopConstants.h>

// The Tahoe x86-64 cache stores these as CGFloat values; 0.23f and 0.3f
// preserve the values observed in its constant section.
const CGFloat NSFontWeightRegular = 0.0;
const CGFloat NSFontWeightMedium = 0.23f;
const CGFloat NSFontWeightSemibold = 0.3f;
const CGFloat NSFontWeightUltraLight = -0.8;
const CGFloat NSFontWeightThin = -0.6;
const CGFloat NSFontWeightLight = -0.4;
const CGFloat NSFontWeightBold = 0.4;
const CGFloat NSFontWeightHeavy = 0.56;
const CGFloat NSFontWeightBlack = 0.62;
NSString * const NSFontWeightTrait = @"NSCTFontWeightTrait";

NSString * const NSPasteboardTypeFileURL = @"public.file-url";
NSString * const NSPasteboardTypeString = @"public.utf8-plain-text";
NSString * const NSPasteboardTypeRTF = @"public.rtf";
NSString * const NSPasteboardTypeRTFD = @"com.apple.flat-rtfd";
NSString * const NSPasteboardTypePNG = @"public.png";
NSString * const NSPasteboardTypeHTML = @"public.html";
NSString * const NSPasteboardTypePDF = @"com.adobe.pdf";
NSString * const NSPasteboardTypeTIFF = @"public.tiff";
NSString * const NSPasteboardTypeURL = @"public.url";
NSString * const NSPasteboardTypeColor = @"com.apple.cocoa.pasteboard.color";
NSString * const NSPasteboardTypeFont = @"com.apple.cocoa.pasteboard.font";
NSString * const NSPasteboardTypeRuler = @"com.apple.cocoa.pasteboard.ruler";
NSString * const NSPasteboardTypeSound = @"com.apple.cocoa.pasteboard.sound";
NSString * const NSPasteboardTypeMultipleTextSelection =
    @"com.apple.cocoa.pasteboard.multiple-text-selection";
NSString * const NSPasteboardTypeFindPanelSearchOptions =
    @"com.apple.cocoa.pasteboard.find-panel-search-options";
NSString * const NSPasteboardTypeTextFinderOptions =
    @"com.apple.cocoa.pasteboard.textfinder-options";
NSString * const NSPasteboardTypeTabularText =
    @"com.apple.cocoa.pasteboard.tabular-text";
NSString * const NSPasteboardURLReadingFileURLsOnlyKey =
    @"NSPasteboardURLReadingFileURLsOnlyKey";
NSString * const NSViewFrameDidChangeNotification =
    @"NSViewFrameDidChangeNotification";
NSString * const NSViewBoundsDidChangeNotification =
    @"NSViewBoundsDidChangeNotification";
NSString * const NSTableViewSelectionDidChangeNotification =
    @"NSTableViewSelectionDidChangeNotification";
NSString * const NSTableViewSelectionIsChangingNotification =
    @"NSTableViewSelectionIsChangingNotification";
NSString * const NSOptionsKey = @"NSOptions";
NSString * const NSObservedObjectKey = @"NSObservedObject";
NSString * const NSObservedKeyPathKey = @"NSObservedKeyPath";
NSString * const NSCollectionElementKindSectionHeader =
    @"NSCollectionElementKindSectionHeader";
NSString * const NSCollectionElementKindSectionFooter =
    @"NSCollectionElementKindSectionFooter";
NSString * const NSImageNameApplicationIcon = @"NSApplicationIcon";
NSString * const NSImageNameCaution = @"NSCaution";
NSString * const NSImageNameNetwork = @"NSNetwork";

void NSUpdateDynamicServices(void)
{
    // The pearOS service registry is owned by the host session. Applications
    // call this after publishing their servicesProvider; without a registry
    // client the explicit no-op contract keeps launch paths stable.
}
NSString * const NSToolbarFlexibleSpaceItemIdentifier =
    @"NSToolbarFlexibleSpaceItem";
NSString * const NSToolbarSpaceItemIdentifier = @"NSToolbarSpaceItem";
NSString * const NSScrollViewWillStartLiveScrollNotification =
    @"NSScrollViewWillStartLiveScrollNotification";
NSString * const NSScrollViewDidLiveScrollNotification =
    @"NSScrollViewDidLiveScrollNotification";
NSString * const NSScrollViewDidEndLiveScrollNotification =
    @"NSScrollViewDidEndLiveScrollNotification";
NSString * const NSWindowDidBecomeKeyNotification =
    @"NSWindowDidBecomeKeyNotification";
NSString * const NSWindowDidBecomeMainNotification =
    @"NSWindowDidBecomeMainNotification";
NSString * const NSWindowDidResignKeyNotification =
    @"NSWindowDidResignKeyNotification";
NSString * const NSWindowDidResignMainNotification =
    @"NSWindowDidResignMainNotification";
NSString * const NSWindowDidResizeNotification =
    @"NSWindowDidResizeNotification";
NSString * const NSWindowWillCloseNotification =
    @"NSWindowWillCloseNotification";
NSString * const NSWindowWillMoveNotification = @"NSWindowWillMoveNotification";
NSString * const NSWindowDidMoveNotification = @"NSWindowDidMoveNotification";
NSString * const NSWindowDidChangeScreenNotification =
    @"NSWindowDidChangeScreenNotification";
NSString * const NSWindowWillMiniaturizeNotification =
    @"NSWindowWillMiniaturizeNotification";
NSString * const NSWindowDidMiniaturizeNotification =
    @"NSWindowDidMiniaturizeNotification";
NSString * const NSWindowDidDeminiaturizeNotification =
    @"NSWindowDidDeminiaturizeNotification";
NSString * const NSApplicationDidChangeScreenParametersNotification =
    @"NSApplicationDidChangeScreenParametersNotification";
