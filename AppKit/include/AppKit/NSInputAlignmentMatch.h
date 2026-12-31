// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSInputAlignmentGuide.h>
#import <AppKit/NSInputAlignmentItem.h>
#import <Foundation/NSObject.h>

@protocol NSInputAlignmentMatch <NSObject>
- (id<NSInputAlignmentItem>)item;
- (id<NSInputAlignmentGuide>)alignmentGuide;
- (id<NSInputAlignmentGuide>)itemRepresentativeGuide;
@end

@interface _NSInputAlignmentMatch : NSObject <NSInputAlignmentMatch> {
@private
    NSPoint _delta;
    signed char _alignsX;
    signed char _alignsY;
    _NSInputAlignmentItem *_item;
    NSInputAlignmentGuide *_itemRepresentativeGuide;
    NSInputAlignmentGuide *_alignmentGuide;
}
- (instancetype)initWithItem:(_NSInputAlignmentItem *)item
       itemRepresentativeGuide:(NSInputAlignmentGuide *)itemGuide
              alignmentGuide:(NSInputAlignmentGuide *)alignmentGuide
                       delta:(NSPoint)delta alignsX:(BOOL)alignsX alignsY:(BOOL)alignsY;
@end
