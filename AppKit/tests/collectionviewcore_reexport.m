// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>

@interface NSCollectionLayoutSize : NSObject
@end

// This direct class reference exercises symbol propagation through AppKit's
// CollectionViewCore reexport when that dependency is staged.
Class collectionViewCoreClass(void) {
    return [NSCollectionLayoutSize class];
}

int main(void) {
    return collectionViewCoreClass() == Nil;
}
