// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentControllerSession.h>
#import <AppKit/NSInputAlignmentMatch.h>
#import <AppKit/NSInputAlignmentController.h>
#import <Foundation/NSValue.h>

@implementation _NSInputAlignmentControllerSession
- (id)item { return _item.item; }
- (instancetype)initWithItem:(id<NSInputAlignmentItem>)item
 controller:(NSInputAlignmentController *)controller
{
    self = [super init];
    if (self != nil) {
        _item = [[_NSInputAlignmentItem alloc] initWithItem:item];
        _controller = controller;
        _alignmentGuidesAffectingItem = @[];
    }
    return self;
}
- (void)setAlignmentGuidesAffectingItem:(id)item
{
    if ([item isKindOfClass:[NSArray class]]) {
        _alignmentGuidesAffectingItem = [item copy];
        return;
    }
    NSArray *guides = nil;
    if ([item respondsToSelector:@selector(alignmentGuides)])
        guides = [item alignmentGuides];
    else if ([item respondsToSelector:@selector(inputAlignmentGuides)])
        guides = [item inputAlignmentGuides];
    _alignmentGuidesAffectingItem = [guides copy] ?: @[];
}
- (id)alignItemUsingFilter:(NSInputAlignmentFilter *)filter
{
    _activeFilter = filter;
    NSMutableArray *matches = [NSMutableArray array];
    for (NSInputAlignmentGuide *itemGuide in _item.representativeGuides) {
        NSArray *itemValues = [itemGuide referenceValues];
        for (NSInputAlignmentGuide *guide in _alignmentGuidesAffectingItem) {
            if ([guide guideType] != [itemGuide guideType])
                continue;
            NSArray *guideValues = [guide referenceValues];
            for (id itemValue in itemValues) {
              for (id guideValue in guideValues) {
                NSPoint itemPoint = [itemValue respondsToSelector:@selector(pointValue)]
                    ? [itemValue pointValue] : NSMakePoint([itemValue doubleValue], 0.0);
                NSPoint guidePoint = [guideValue respondsToSelector:@selector(pointValue)]
                    ? [guideValue pointValue] : NSMakePoint([guideValue doubleValue], 0.0);
                NSPoint delta = NSMakePoint(guidePoint.x - itemPoint.x,
                                            guidePoint.y - itemPoint.y);
                if (delta.x == 0.0 && delta.y == 0.0)
                    continue;
                if (filter != nil
                    && ![filter processAlignment:delta ofReference:_item againstGuide:guide])
                    continue;
                BOOL alignsX = delta.x != 0.0 && delta.y == 0.0;
                BOOL alignsY = delta.y != 0.0 && delta.x == 0.0;
                [matches addObject:[[_NSInputAlignmentMatch alloc]
                    initWithItem:_item itemRepresentativeGuide:itemGuide
                    alignmentGuide:guide delta:delta alignsX:alignsX alignsY:alignsY]];
              }
            }
        }
    }
    return matches;
}
@end
