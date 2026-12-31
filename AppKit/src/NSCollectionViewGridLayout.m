// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewGridLayout.h>

@implementation NSCollectionViewGridLayout {
    NSUInteger _maximumNumberOfRows;
    NSUInteger _maximumNumberOfColumns;
}
@synthesize maximumNumberOfRows = _maximumNumberOfRows;
@synthesize maximumNumberOfColumns = _maximumNumberOfColumns;

// TODO: Apply row/column caps to per-section placement once Tahoe grid sizing
// evidence is available; the current superclass provides deterministic flow geometry.
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        self.scrollDirection = NSCollectionViewScrollDirectionHorizontal;
    return self;
}
@end
