// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSView;
@class NSWindow;
@interface NSFocusStack : NSObject {
@private
    struct __CFArray *_stack;
    long long _topIndex;
    struct { unsigned int _noAltHandler:1; unsigned int _reserved:31; } _fsFlags;
}
+ (instancetype)currentFocusStack;
- (void)focusView:(NSView *)view inWindow:(NSWindow *)window;
- (void)unfocusView:(NSView *)view;
- (void)popTopView;
- (NSView *)focusedView;
- (void)performWithFocusView:(NSView *)view inWindow:(NSWindow *)window usingBlock:(void (^)(void))block;
@end
