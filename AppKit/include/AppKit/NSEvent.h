// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>

typedef NS_ENUM(NSUInteger, NSEventType) {
    NSEventTypeKeyDown = 10,
    NSEventTypeKeyUp = 11,
    NSEventTypeFlagsChanged = 12,
};

// Key-only subset. Event creation and server transport are internal for now.
@interface NSEvent : NSObject
@property (nonatomic, readonly) NSEventType type;
@property (nonatomic, readonly) unsigned short keyCode;
@end
