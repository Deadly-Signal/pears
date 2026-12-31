// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

typedef NSInteger NSCollectionViewItemOther;
typedef NSInteger NSCollectionViewItemInsert;
typedef NSInteger NSCollectionViewItemDelete;
typedef NSInteger NSCollectionViewItemMove;
typedef NSInteger NSCollectionViewItemReload;

@interface NSCollectionViewUpdateItem : NSObject {
@private
    id _indexPath;
    id _newIndexPath;
    NSInteger _updateAction;
}
@property (nonatomic, readonly, copy) id indexPath;
- (id)newIndexPath __attribute__((objc_method_family(none)));
@property (nonatomic, readonly, copy) id newIndexPath;
@property (nonatomic, readonly) NSInteger updateAction;
- (instancetype)initWithIndexPath:(id)indexPath
                     forUpdateAction:(NSInteger)updateAction;
@end
