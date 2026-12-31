// SPDX-License-Identifier: MIT
// Test-only CollectionViewCore shim for the disposable guest test.
// Our AppKit resolves no symbols from CollectionViewCore; it only needs the
// reexported dylib to exist and export NSCollectionLayoutSize for the
// repository reexport fixture.

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface NSCollectionLayoutSize : NSObject
@end

@implementation NSCollectionLayoutSize
@end
