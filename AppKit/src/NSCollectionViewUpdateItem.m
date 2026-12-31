// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewUpdateItem.h>

@implementation NSCollectionViewUpdateItem
@synthesize indexPath = _indexPath, newIndexPath = _newIndexPath;
@synthesize updateAction = _updateAction;

- (instancetype)initWithIndexPath:(id)indexPath
                  forUpdateAction:(NSInteger)updateAction
{
    self = [super init];
    if (self != nil) {
        _indexPath = [indexPath copy];
        _newIndexPath = nil;
        _updateAction = updateAction;
    }
    return self;
}
@end
