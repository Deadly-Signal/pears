// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewCompositionalLayout.h>
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>

@implementation NSCollectionViewCompositionalLayout
@synthesize configuration = _configuration;

- (instancetype)initWithSection:(NSCollectionLayoutSection *)section
{
    return [self initWithSection:section configuration:nil];
}

- (instancetype)initWithSection:(NSCollectionLayoutSection *)section
                  configuration:(NSCollectionViewCompositionalLayoutConfiguration *)configuration
{
    self = [self initWithSectionProvider:^id(NSInteger index, id environment) {
        (void)index; (void)environment;
        return section;
    } configuration:configuration];
    if (self != nil)
        _layoutSectionTemplate = section;
    return self;
}

- (instancetype)initWithSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider
{
    return [self initWithSectionProvider:provider configuration:nil];
}

- (instancetype)initWithSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider
                          configuration:(NSCollectionViewCompositionalLayoutConfiguration *)configuration
{
    self = [super init];
    if (self != nil) {
        _layoutSectionProvider = [provider copy];
        _configuration = configuration != nil ? [configuration copy] :
            [NSCollectionViewCompositionalLayoutConfiguration defaultConfiguration];
    }
    return self;
}

- (instancetype)initWithLayoutSection:(NSCollectionLayoutSection *)section
{
    return [self initWithSection:section];
}

- (instancetype)initWithLayoutSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider
{
    return [self initWithSectionProvider:provider];
}

- (void)setConfiguration:(NSCollectionViewCompositionalLayoutConfiguration *)configuration
{
    _configuration = [configuration copy] ?: [NSCollectionViewCompositionalLayoutConfiguration defaultConfiguration];
    [self invalidateLayout];
}

- (void)prepareLayout
{
    [super prepareLayout];
    if (_layoutSectionProvider != nil && _collectionView != nil) {
        NSInteger count = 1;
        id source = [_collectionView dataSource];
        SEL selector = @selector(numberOfSectionsInCollectionView:);
        if ([source respondsToSelector:selector])
            count = ((NSInteger (*)(id, SEL, id))objc_msgSend)(source, selector, _collectionView);
        for (NSInteger index = 0; index < count; ++index)
            (void)_layoutSectionProvider(index, nil);
    }
}

- (NSArray *)layoutAttributesForElementsInRect:(NSRect)rect
{
    (void)rect;
    // TODO: Resolve NSCollectionLayoutSection geometry after NSCollectionLayoutItem/Group exist.
    return @[];
}

- (NSSize)collectionViewContentSize
{
    return _collectionView != nil ? [_collectionView bounds].size : NSZeroSize;
}
@end
