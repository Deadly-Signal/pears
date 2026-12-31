// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentItem.h>
#import <Foundation/NSNumber.h>

@implementation _NSInputAlignmentItem
- (instancetype)initWithItem:(id<NSInputAlignmentItem>)item
{
    self = [super init];
    if (self) {
        _item = item;
        [self _updateRepresentativeGuides];
    }
    return self;
}
- (id<NSInputAlignmentItem>)item { return _item; }
- (NSArray *)representativeGuides { return _representativeGuides; }
- (void)_updateRepresentativeGuides
{
    NSArray *guides = nil;
    if ([_item respondsToSelector:@selector(alignmentGuides)])
        guides = [_item alignmentGuides];
    else if ([_item respondsToSelector:@selector(inputAlignmentGuides)])
        guides = [_item inputAlignmentGuides];
    _representativeGuides = [guides copy] ?: @[];
}
@end
