// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewCompositionalLayout.h>

@implementation NSCollectionViewCompositionalLayoutConfiguration
@synthesize scrollDirection = _scrollDirection;
@synthesize interSectionSpacing = _interSectionSpacing;
@synthesize boundarySupplementaryItems = _boundarySupplementaryItems;

+ (instancetype)defaultConfiguration
{
    return [[self alloc] initWithScrollDirection:0 interSectionSpacing:0.0
                       boundarySupplementaryItems:@[] safeAreaReference:0];
}

- (instancetype)initWithScrollDirection:(NSInteger)direction
                    interSectionSpacing:(double)spacing
              boundarySupplememtaryItems:(NSArray *)items
                     safeAreaReference:(NSInteger)reference
{
    return [self initWithScrollDirection:direction interSectionSpacing:spacing
                boundarySupplementaryItems:items safeAreaReference:reference];
}

- (instancetype)init
{
    return [self initWithScrollDirection:0 interSectionSpacing:0.0
               boundarySupplementaryItems:@[] safeAreaReference:0];
}

- (instancetype)initWithScrollDirection:(NSInteger)direction
                    interSectionSpacing:(double)spacing
              boundarySupplementaryItems:(NSArray *)items
                     safeAreaReference:(NSInteger)reference
{
    self = [super init];
    if (self != nil) {
        _scrollDirection = direction;
        _interSectionSpacing = spacing >= 0.0 ? spacing : 0.0;
        _boundarySupplementaryItems = [items copy] ?: @[];
        _safeAreaReference = reference;
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[[self class] alloc] initWithScrollDirection:_scrollDirection
                                      interSectionSpacing:_interSectionSpacing
                                boundarySupplementaryItems:_boundarySupplementaryItems
                                       safeAreaReference:_safeAreaReference];
}
@end
