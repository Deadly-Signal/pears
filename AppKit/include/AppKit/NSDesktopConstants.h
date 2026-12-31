// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSString.h>

// Tahoe exports these shared desktop constants from AppKit.
FOUNDATION_EXPORT const CGFloat NSFontWeightRegular;
FOUNDATION_EXPORT const CGFloat NSFontWeightMedium;
FOUNDATION_EXPORT const CGFloat NSFontWeightSemibold;

FOUNDATION_EXPORT NSString * const NSPasteboardTypeFileURL;
FOUNDATION_EXPORT NSString * const NSPasteboardURLReadingFileURLsOnlyKey;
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
