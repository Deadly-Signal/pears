// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSWindow;

@interface NSWindowActivationRequestOptions : NSObject {
@private
    signed char _becomeKey;
    signed char _allowAnimation;
    signed char _recalculateKeyWindow;
    signed char _forDockMiniaturize;
    signed char _preferConditionalOrdering;
    signed char _needsSheetAnimation;
    signed char _uninhibitedOrdering;
    signed char _synchronizingOrderingGroupVisibility;
    signed char _forHideUnhide;
    __weak id _requestor;
    unsigned long long _preferredPresentationStyle;
    long long _orderingMode;
    long long _relativeTo;
}
+ (instancetype)windowActivationRequestOptionsWithOrderingMode:(long long)mode relativeTo:(long long)relativeTo;
+ (instancetype)windowActivationRequestOptionsWithRequestor:(id)requestor;
@property long long relativeTo;
@property signed char recalculateKeyWindow;
@property signed char forDockMiniaturize;
@property signed char preferConditionalOrdering;
@property signed char allowAnimation;
@property signed char needsSheetAnimation;
@property signed char uninhibitedOrdering;
@property signed char synchronizingOrderingGroupVisibility;
@property signed char forHideUnhide;
@property (readonly, weak) NSWindow *requestingWindow;
@property (readonly) unsigned long long tileSpaceToJoin;
@property (weak) id requestor;
@property unsigned long long preferredPresentationStyle;
@property signed char becomeKey;
@property long long orderingMode;
@end
