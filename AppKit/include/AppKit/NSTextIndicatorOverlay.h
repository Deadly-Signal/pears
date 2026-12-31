// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSClipView;
@interface NSTextIndicatorOverlay : NSView {
@private
    id _geometryObserver;
    NSView *_maskProviderView;
    NSView *_maskReferenceView;
    NSClipView *_observedClipView;
}
@property (retain, nonatomic) NSClipView *observedClipView;
+ (BOOL)clipsToBounds;
+ (id)maskReferenceClassNames;
+ (void)setMaskReferenceClassNames:(id)names;
- (NSRect)computeMaskRect;
- (void)layout;
@end
