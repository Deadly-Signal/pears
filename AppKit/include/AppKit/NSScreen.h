// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSArray;

// Single-display screen geometry supplied by the pearOS window connection.
// The opaque state preserves Tahoe's measured instance size and ivar offset.
@interface NSScreen : NSObject {
@private
    unsigned char _state[304];
}
+ (NSArray *)screens;
+ (instancetype)mainScreen;
@property (nonatomic, readonly) int depth;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect visibleFrame;
@property (nonatomic, readonly) double backingScaleFactor;
- (NSInteger)screenNumber;
@end
