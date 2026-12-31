// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewCompositionalLayout.h>
#import <AppKit/NSCollectionView.h>
#import <AppKit/NSCollectionViewFlowLayout.h>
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
    if (_collectionView == nil)
        return @[];
    // TODO: Resolve provider-returned section/group dimensions into item
    // attributes after layout-item/group dimension resolution and an
    // NSCollectionViewLayoutEnvironment implementation are available.
    NSCollectionViewFlowLayout *fallback =
        [[NSCollectionViewFlowLayout alloc] init];
    fallback.collectionView = _collectionView;
    fallback.scrollDirection = (NSCollectionViewScrollDirection)
        _configuration.scrollDirection;
    return [fallback layoutAttributesForElementsInRect:rect] ?: @[];
}

- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)path
{
    if (_collectionView == nil)
        return nil;
    NSCollectionViewFlowLayout *fallback =
        [[NSCollectionViewFlowLayout alloc] init];
    fallback.collectionView = _collectionView;
    fallback.scrollDirection = (NSCollectionViewScrollDirection)
        _configuration.scrollDirection;
    return [fallback layoutAttributesForItemAtIndexPath:path];
}

- (NSSize)collectionViewContentSize
{
    if (_collectionView == nil)
        return NSZeroSize;
    NSCollectionViewFlowLayout *fallback =
        [[NSCollectionViewFlowLayout alloc] init];
    fallback.collectionView = _collectionView;
    fallback.scrollDirection = (NSCollectionViewScrollDirection)
        _configuration.scrollDirection;
    return [fallback collectionViewContentSize];
}
@end
