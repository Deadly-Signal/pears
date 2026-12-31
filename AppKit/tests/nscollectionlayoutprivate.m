// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutDimension.h>
#import <AppKit/NSCollectionLayoutSize.h>
#import <AppKit/NSCollectionLayoutSpacing.h>
#import <AppKit/NSCollectionLayoutEdgeSpacing.h>
#import <AppKit/NSCollectionLayoutAnchor.h>
#import <AppKit/NSCollectionLayoutItem.h>
#import <AppKit/NSCollectionLayoutGroup.h>
#import <AppKit/NSCollectionLayoutSection.h>
#import <assert.h>

int main(void)
{
    _NSCollectionLayoutDimension *fraction = [_NSCollectionLayoutDimension fractionalWidth:0.5];
    assert(fraction.isFractionalWidth && fraction.dimension == 0.5);
    _NSCollectionLayoutSize *size = [_NSCollectionLayoutSize sizeWithWidth:fraction height:[_NSCollectionLayoutDimension estimated:24.0]];
    assert(size.width == fraction && size.height.isEstimated);
    _NSCollectionLayoutSpacing *spacing = [_NSCollectionLayoutSpacing flexibleSpacing:8.0];
    assert(spacing.isFlexibleSpacing && spacing.spacing == 8.0);
    _NSCollectionLayoutEdgeSpacing *edges = [_NSCollectionLayoutEdgeSpacing spacingForLeading:spacing top:nil trailing:nil bottom:nil];
    assert(edges.leading == spacing && edges.top == nil);
    _NSCollectionLayoutAnchor *anchor = [_NSCollectionLayoutAnchor layoutAnchorWithEdges:3 unitOffset:NSZeroPoint];
    assert(anchor.edges == 3);
    _NSCollectionLayoutItem *item = [_NSCollectionLayoutItem itemWithSize:size];
    _NSCollectionLayoutGroup *group = [_NSCollectionLayoutGroup horizontalGroupWithSize:size subitems:@[item]];
    _NSCollectionLayoutSection *section = [_NSCollectionLayoutSection layoutSectionWithLayoutGroup:group];
    assert(section && group.isHorizontalGroup);
    return 0;
}
