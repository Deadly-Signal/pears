// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@interface NSDraggingImageComponent : NSObject {
@private
    NSString *_key;
    id _contents;
    NSRect _frame;
}

+ (instancetype)draggingImageComponentWithKey:(NSString *)key;
- (instancetype)initWithKey:(NSString *)key;
// Internal CoreDrag adapter entry points present in Tahoe's class metadata.
+ (instancetype)_imageComponentWithCoreDragComponent:(id)component;
- (instancetype)_initWithCoreDragComponent:(id)component;
@property (atomic, copy) NSString *key;
@property (atomic, retain) id contents;
@property (nonatomic) NSRect frame;
@property (nonatomic, readonly) id image;
- (id (^)(void))animationKeyFrameBlock;
@end
