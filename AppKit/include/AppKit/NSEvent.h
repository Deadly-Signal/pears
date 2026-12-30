// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSWindow;

typedef NS_ENUM(NSUInteger, NSEventType) {
    NSEventTypeKeyDown = 10,
    NSEventTypeKeyUp = 11,
    NSEventTypeFlagsChanged = 12,
    NSEventTypeMouseMoved = 5,
    NSEventTypeLeftMouseDown = 1,
    NSEventTypeLeftMouseUp = 2,
    NSEventTypeLeftMouseDragged = 6,
    NSEventTypeRightMouseDown = 3,
    NSEventTypeRightMouseUp = 4,
    NSEventTypeRightMouseDragged = 7,
    NSEventTypeOtherMouseDown = 25,
    NSEventTypeOtherMouseUp = 26,
    NSEventTypeOtherMouseDragged = 27,
    NSEventTypeScrollWheel = 22,
};

typedef NSUInteger NSEventModifierFlags;
typedef unsigned long long NSEventMask;
enum { NSEventMaskAny = (unsigned long long)-1 };
enum {
    NSEventModifierFlagCapsLock = 1UL << 16,
    NSEventModifierFlagShift = 1UL << 17,
    NSEventModifierFlagControl = 1UL << 18,
    NSEventModifierFlagOption = 1UL << 19,
    NSEventModifierFlagCommand = 1UL << 20,
    NSEventModifierFlagNumericPad = 1UL << 21,
    NSEventModifierFlagHelp = 1UL << 22,
    NSEventModifierFlagFunction = 1UL << 23,
};

// Provisional key, pointer, and scroll subset supplied by the pearOS server.
@interface NSEvent : NSObject
@property (nonatomic, readonly) NSEventType type;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, readonly) unsigned short keyCode;
@property (nonatomic, readonly) NSPoint locationInWindow;
@property (nonatomic, readonly) NSInteger buttonNumber;
@property (nonatomic, readonly) NSEventModifierFlags modifierFlags;
@property (nonatomic, readonly) double scrollingDeltaX;
@property (nonatomic, readonly) double scrollingDeltaY;
@property (nonatomic, readonly) signed char hasPreciseScrollingDeltas;
@end
