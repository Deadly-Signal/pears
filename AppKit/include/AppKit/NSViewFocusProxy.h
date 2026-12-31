// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@class NSView;
@class NSArray;
@interface NSViewFocusProxy : NSObject {
@private
    id _dependencyInfo;
    NSView *_view;
}
- (instancetype)initWithView:(NSView *)view;
@property(readonly, weak) NSView *view;
- (NSRect)bounds;
- (NSRect)frame;
- (signed char)isFlipped;
- (signed char)canBecomeFocused;
- (NSArray *)preferredFocusEnvironments;
- (NSArray *)focusItemsInRect:(NSRect)rect;
@end
