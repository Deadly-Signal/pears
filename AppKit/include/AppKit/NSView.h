// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>

@class NSArray<ObjectType>;
@class NSWindow;
@class NSMutableArray<ObjectType>;

// Keep the commonly used fields at Tahoe offsets. The opaque tail reserves
// unimplemented Tahoe view storage so subclasses begin at the correct offset.
@interface NSView : NSResponder {
@private
    id _trackingAreaHelper;
    id _frameMatrix;
    __weak NSView *_superview;
    id _dragTypes;
    id _viewRoot;
    NSRect _frame;
    NSRect _bounds;
    NSMutableArray<NSView *> *_subviews;
    unsigned char _abiReservedViewState[0x188];
}
- (instancetype)initWithFrame:(NSRect)frame;
- (void)setBounds:(NSRect)bounds;
- (void)setBoundsOrigin:(NSPoint)origin;
- (void)setBoundsSize:(NSSize)size;
- (void)setFrame:(NSRect)frame;
- (void)setFrameOrigin:(NSPoint)origin;
- (void)setFrameSize:(NSSize)size;
- (BOOL)isFlipped;
- (NSPoint)convertPoint:(NSPoint)point toView:(NSView *)view;
- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view;
- (NSView *)hitTest:(NSPoint)point;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect bounds;
@property (nonatomic, getter=isHidden) BOOL hidden;
@property (nonatomic, readonly, getter=isHiddenOrHasHiddenAncestor) BOOL hiddenOrHasHiddenAncestor;
@property (nonatomic) NSUInteger autoresizingMask;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, readonly, weak) NSView *superview;
@property (nonatomic, readonly, copy) NSArray<NSView *> *subviews;
- (void)drawRect:(NSRect)dirtyRect;
- (void)setNeedsDisplay:(BOOL)needsDisplay;
- (void)display;
- (void)addSubview:(NSView *)view;
- (void)removeFromSuperview;
@end
