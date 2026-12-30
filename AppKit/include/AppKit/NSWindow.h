// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>
#import <Foundation/NSGeometry.h>
#include <stdint.h>

@class NSView;
@class NSEvent;
@class NSString;
typedef unsigned long NSWindowStyleMask;
typedef unsigned long NSBackingStoreType;

// A provisional, undecorated window slice; not yet Tahoe ABI complete.
@interface NSWindow : NSResponder {
@private
    struct {
        void *backend;
        int connection;
        uint32_t window;
        int visible;
    } _window;
    struct {
        void *connection;
        uint32_t held_window;
        int held_buttons;
    } _transport;
    struct {
        const void *ops;
        void *context;
        int connection;
        uint32_t window;
        void *surface;
        void *buffer;
        int bound;
    } _surface;
    uint64_t _eventToken;
    NSView *_contentView;
    __weak NSResponder *_firstResponder;
    BOOL _changingFirstResponder;
    BOOL _displaying;
    BOOL _closePending;
    double _screenHeight;
    NSRect _frame;
    NSString *_title;
    __weak NSView *_mouseDownViews[32];
    // TODO: Replace local window state with Tahoe field-by-field layout.
    unsigned char _abiTailPadding[0x40];
}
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
- (void)orderOut:(id)sender;
- (void)close;
@end
