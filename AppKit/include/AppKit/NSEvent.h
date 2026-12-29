// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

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
};

// Provisional key and mouse subset; server button transitions are not routed.
@interface NSEvent : NSObject
@property (nonatomic, readonly) NSEventType type;
@property (nonatomic, readonly) unsigned short keyCode;
@property (nonatomic, readonly) NSPoint locationInWindow;
@property (nonatomic, readonly) NSInteger buttonNumber;
@end
