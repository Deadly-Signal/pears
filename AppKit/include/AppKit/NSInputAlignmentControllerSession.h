// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSInputAlignmentController.h>
#import <AppKit/NSInputAlignmentFilter.h>

@interface _NSInputAlignmentControllerSession : NSObject {
@private
    _NSInputAlignmentItem *_item;
    NSInputAlignmentController *_controller;
    NSArray *_alignmentGuidesAffectingItem;
    NSInputAlignmentFilter *_activeFilter;
}
- (instancetype)initWithItem:(id<NSInputAlignmentItem>)item
 controller:(NSInputAlignmentController *)controller;
- (id)item;
- (id)alignItemUsingFilter:(NSInputAlignmentFilter *)filter;
- (void)setAlignmentGuidesAffectingItem:(id)item;
@end
