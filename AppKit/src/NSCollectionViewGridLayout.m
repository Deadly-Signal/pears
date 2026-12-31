// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewGridLayout.h>

@implementation NSCollectionViewGridLayout {
    NSUInteger _maximumNumberOfRows;
    NSUInteger _maximumNumberOfColumns;
}
@synthesize maximumNumberOfRows = _maximumNumberOfRows;
@synthesize maximumNumberOfColumns = _maximumNumberOfColumns;

// TODO: Apply row/column caps after Tahoe grid sizing and section-break behavior
// are measured; the superclass currently supplies flow geometry and neither
// measured cap semantics nor the section-break data are available here.
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        self.scrollDirection = NSCollectionViewScrollDirectionHorizontal;
    return self;
}
@end
