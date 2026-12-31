// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSAffineTransform;

@interface NSTextSelectionRect : NSObject
@property (readonly, nonatomic) NSRect rect;
@property (readonly, nonatomic) long long writingDirection;
@property (readonly, nonatomic, getter=isVertical) BOOL vertical;
@property (readonly, nonatomic) NSAffineTransform *transform;
- (instancetype)initWithRect:(NSRect)rect writingDirection:(long long)direction
                    isVertical:(BOOL)vertical transform:(NSAffineTransform *)transform;
@end
