// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentMatch.h>
#import <Foundation/NSNumber.h>

@implementation _NSInputAlignmentMatch
- (instancetype)initWithItem:(_NSInputAlignmentItem *)item
       itemRepresentativeGuide:(NSInputAlignmentGuide *)itemGuide
              alignmentGuide:(NSInputAlignmentGuide *)alignmentGuide
                       delta:(NSPoint)delta alignsX:(BOOL)alignsX alignsY:(BOOL)alignsY
{
    self = [super init];
    if (self) {
        _item = item;
        _itemRepresentativeGuide = itemGuide;
        _alignmentGuide = alignmentGuide;
        _delta = delta;
        _alignsX = alignsX;
        _alignsY = alignsY;
    }
    return self;
}
- (id<NSInputAlignmentItem>)item { return _item.item; }
- (id<NSInputAlignmentGuide>)alignmentGuide { return _alignmentGuide; }
- (id<NSInputAlignmentGuide>)itemRepresentativeGuide { return _itemRepresentativeGuide; }
@end
