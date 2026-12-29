// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>

@class NSView;
@class NSEvent;
@class NSString;
typedef unsigned long NSWindowStyleMask;
typedef unsigned long NSBackingStoreType;

// A provisional, undecorated window slice; not yet Tahoe ABI complete.
@interface NSWindow : NSResponder
- (instancetype)initWithContentRect:(NSRect)rect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backing
                              defer:(BOOL)defer;
@property (nonatomic, strong) NSView *contentView;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, readonly, getter=isVisible) BOOL visible;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSResponder *firstResponder;
- (void)setFrameOrigin:(NSPoint)origin;
- (NSPoint)convertPointToScreen:(NSPoint)point;
- (NSPoint)convertPointFromScreen:(NSPoint)point;
- (NSRect)convertRectToScreen:(NSRect)rect;
- (NSRect)convertRectFromScreen:(NSRect)rect;
- (BOOL)makeFirstResponder:(NSResponder *)responder;
- (void)sendEvent:(NSEvent *)event;
- (void)display;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)close;
@end
