// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSString.h>

// Tahoe exports these shared desktop constants from AppKit.
FOUNDATION_EXPORT const CGFloat NSFontWeightRegular;
FOUNDATION_EXPORT const CGFloat NSFontWeightMedium;
FOUNDATION_EXPORT const CGFloat NSFontWeightSemibold;
FOUNDATION_EXPORT const CGFloat NSFontWeightUltraLight;
FOUNDATION_EXPORT const CGFloat NSFontWeightThin;
FOUNDATION_EXPORT const CGFloat NSFontWeightLight;
FOUNDATION_EXPORT const CGFloat NSFontWeightBold;
FOUNDATION_EXPORT const CGFloat NSFontWeightHeavy;
FOUNDATION_EXPORT const CGFloat NSFontWeightBlack;
FOUNDATION_EXPORT NSString * const NSFontWeightTrait;

FOUNDATION_EXPORT NSString * const NSPasteboardTypeFileURL;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeString;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeRTF;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeRTFD;
FOUNDATION_EXPORT NSString * const NSPasteboardTypePNG;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeHTML;
FOUNDATION_EXPORT NSString * const NSPasteboardTypePDF;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeTIFF;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeURL;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeColor;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeFont;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeRuler;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeSound;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeMultipleTextSelection;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeFindPanelSearchOptions;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeTextFinderOptions;
FOUNDATION_EXPORT NSString * const NSPasteboardTypeTabularText;
FOUNDATION_EXPORT NSString * const NSPasteboardURLReadingFileURLsOnlyKey;
FOUNDATION_EXPORT NSString * const NSViewFrameDidChangeNotification;
FOUNDATION_EXPORT NSString * const NSViewBoundsDidChangeNotification;
FOUNDATION_EXPORT NSString * const NSTableViewSelectionDidChangeNotification;
FOUNDATION_EXPORT NSString * const NSTableViewSelectionIsChangingNotification;
FOUNDATION_EXPORT NSString * const NSOptionsKey;
FOUNDATION_EXPORT NSString * const NSObservedObjectKey;
FOUNDATION_EXPORT NSString * const NSObservedKeyPathKey;
FOUNDATION_EXPORT NSString * const NSCollectionElementKindSectionHeader;
FOUNDATION_EXPORT NSString * const NSCollectionElementKindSectionFooter;
FOUNDATION_EXPORT NSString * const NSImageNameApplicationIcon;
FOUNDATION_EXPORT NSString * const NSImageNameCaution;
FOUNDATION_EXPORT NSString * const NSImageNameNetwork;
FOUNDATION_EXPORT void NSUpdateDynamicServices(void);
FOUNDATION_EXPORT NSString * const NSToolbarFlexibleSpaceItemIdentifier;
FOUNDATION_EXPORT NSString * const NSToolbarSpaceItemIdentifier;
FOUNDATION_EXPORT NSString * const NSScrollViewWillStartLiveScrollNotification;
FOUNDATION_EXPORT NSString * const NSScrollViewDidLiveScrollNotification;
FOUNDATION_EXPORT NSString * const NSScrollViewDidEndLiveScrollNotification;

// Tahoe-backed window notification names (verified against the Tahoe cache
// export table and __cstring literals).
FOUNDATION_EXPORT NSString * const NSWindowDidBecomeKeyNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidBecomeMainNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidResignKeyNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidResignMainNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidResizeNotification;
FOUNDATION_EXPORT NSString * const NSWindowWillCloseNotification;
FOUNDATION_EXPORT NSString * const NSWindowWillMoveNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidMoveNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidChangeScreenNotification;
FOUNDATION_EXPORT NSString * const NSWindowWillMiniaturizeNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidMiniaturizeNotification;
FOUNDATION_EXPORT NSString * const NSWindowDidDeminiaturizeNotification;
FOUNDATION_EXPORT NSString * const NSApplicationDidChangeScreenParametersNotification;
