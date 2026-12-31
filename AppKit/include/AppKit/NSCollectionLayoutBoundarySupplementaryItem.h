// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutSupplementaryItem.h>
@interface _NSCollectionLayoutBoundarySupplementaryItem : _NSCollectionLayoutSupplementaryItem {
@private NSString *_boundaryElementKind; long long _alignment; NSPoint _offset; signed char _extendsBoundary; signed char _pinToVisibleBounds;
}
@property (nonatomic) signed char extendsBoundary;
@property (nonatomic) signed char pinToVisibleBounds;
@property (readonly, nonatomic) long long alignment;
@property (readonly, nonatomic) NSPoint offset;
+ (instancetype)boundarySupplementaryItemWithSize:(id)size elementKind:(id)kind alignment:(NSInteger)alignment;
+ (instancetype)boundarySupplementaryItemWithSize:(id)size elementKind:(id)kind alignment:(NSInteger)alignment offset:(NSPoint)offset;
@end
