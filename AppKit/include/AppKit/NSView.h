// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>

@class NSArray<ObjectType>;
@class NSWindow;

// Initial geometry slice; this is not yet the complete AppKit interface.
@interface NSView : NSResponder
- (instancetype)initWithFrame:(NSRect)frame;
- (BOOL)isFlipped;
- (NSPoint)convertPoint:(NSPoint)point toView:(NSView *)view;
- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view;
- (NSView *)hitTest:(NSPoint)point;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect bounds;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, readonly, weak) NSView *superview;
@property (nonatomic, readonly, copy) NSArray<NSView *> *subviews;
- (void)drawRect:(NSRect)dirtyRect;
- (void)setNeedsDisplay:(BOOL)needsDisplay;
- (void)display;
- (void)addSubview:(NSView *)view;
- (void)removeFromSuperview;
@end
