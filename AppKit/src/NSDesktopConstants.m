// SPDX-License-Identifier: MIT
#import <AppKit/NSDesktopConstants.h>

// The Tahoe x86-64 cache stores these as CGFloat values; 0.23f and 0.3f
// preserve the values observed in its constant section.
const CGFloat NSFontWeightRegular = 0.0;
const CGFloat NSFontWeightMedium = 0.23f;
const CGFloat NSFontWeightSemibold = 0.3f;

NSString * const NSPasteboardTypeFileURL = @"public.file-url";
NSString * const NSPasteboardURLReadingFileURLsOnlyKey =
    @"NSPasteboardURLReadingFileURLsOnlyKey";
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
