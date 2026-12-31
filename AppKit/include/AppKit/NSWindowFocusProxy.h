// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@class NSWindow;
@class NSArray;
@interface NSWindowFocusProxy : NSObject {
@private
    id _dependencyInfo;
    NSWindow *_window;
}
- (instancetype)initWithWindow:(NSWindow *)window;
@property(readonly, weak) NSWindow *window;
- (NSRect)bounds;
- (NSArray *)preferredFocusEnvironments;
- (NSArray *)focusItemsInRect:(NSRect)rect;
@end
