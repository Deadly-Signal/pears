// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutItem.h>
#import <AppKit/NSCollectionLayoutAnchor.h>
@interface _NSCollectionLayoutDecorationItem : _NSCollectionLayoutItem {
@private NSString *_elementKind; _NSCollectionLayoutAnchor *_containerAnchor; long long _zIndex; Class _registrationViewClass; signed char _isBackgroundDecoration;
}
@property (nonatomic) long long zIndex;
@property (retain, nonatomic, setter=_setRegistrationViewClass:) Class _registrationViewClass;
+ (instancetype)backgroundDecorationItemWithElementKind:(id)kind;
+ (instancetype)decorationItemWithSize:(id)size elementKind:(id)kind containerAnchor:(id)anchor;
- (void)_setRegistrationViewClass:(Class)value;
@end
