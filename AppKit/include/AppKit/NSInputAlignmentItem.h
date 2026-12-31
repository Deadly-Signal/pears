// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>

@protocol NSInputAlignmentItem <NSObject>
@optional
- (NSArray *)alignmentGuides;
- (NSArray *)inputAlignmentGuides;
@end

@interface _NSInputAlignmentItem : NSObject {
@private
    id<NSInputAlignmentItem> _item;
    NSArray *_representativeGuides;
}
- (instancetype)initWithItem:(id<NSInputAlignmentItem>)item;
- (id<NSInputAlignmentItem>)item;
- (NSArray *)representativeGuides;
- (void)_updateRepresentativeGuides;
@end
