// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSInputAlignmentGuide.h>
#import <AppKit/NSInputAlignmentItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>

@class NSInputAlignmentFilter;
@class NSInputAlignmentController;
@protocol NSInputAlignmentControllerDelegate <NSObject>
@optional
- (BOOL)inputAlignmentController:(NSInputAlignmentController *)controller
          shouldAlignOnMatch:(id)match;
@end

@interface NSInputAlignmentController : NSObject {
@private
    __weak id<NSInputAlignmentControllerDelegate> _delegate;
    NSMutableArray *_sessions;
    id _reserved0;
}
@property (weak) id<NSInputAlignmentControllerDelegate> delegate;
+ (NSPoint)alignmentDeltaFromMatches:(NSArray *)matches;
- (id)alignItem:(id<NSInputAlignmentItem>)item usingFilter:(NSInputAlignmentFilter *)filter;
- (id)checkAlignmentOfItem:(id<NSInputAlignmentItem>)item;
- (void)clearAlignmentStateForItem:(id<NSInputAlignmentItem>)item;
- (void)setAlignmentGuides:(NSArray<NSInputAlignmentGuide *> *)guides
             affectingItem:(id<NSInputAlignmentItem>)item;
@end
