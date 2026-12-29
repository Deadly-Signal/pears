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
@property (nonatomic, readonly) NSResponder *firstResponder;
- (BOOL)makeFirstResponder:(NSResponder *)responder;
- (void)sendEvent:(NSEvent *)event;
- (void)display;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)close;
@end
