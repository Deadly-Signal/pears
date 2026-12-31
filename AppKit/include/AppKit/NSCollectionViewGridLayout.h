// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCollectionViewFlowLayout.h>

@interface NSCollectionViewGridLayout : NSCollectionViewFlowLayout
@property (nonatomic) NSUInteger maximumNumberOfRows;
@property (nonatomic) NSUInteger maximumNumberOfColumns;
@end
