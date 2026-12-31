// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSColor;

NS_ASSUME_NONNULL_BEGIN

// NSShadow is shipped by UIFoundation in the shared cache and reached through
// AppKit's UIFoundation reexport on Tahoe. The repository declares the public
// class surface here; the implementation resolves from the reexported image.
@interface NSShadow : NSObject <NSCopying> {
@private
    NSColor *_shadowColor;
    NSSize _shadowOffset;
    double _shadowBlurRadius;
}
- (instancetype)init;
- (instancetype)initWithShadow:(NSShadow *)shadow;
@property (nonatomic) NSSize shadowOffset;
@property (nonatomic) double shadowBlurRadius;
@property (nonatomic, copy, nullable) NSColor *shadowColor;
- (void)set;
@end

NS_ASSUME_NONNULL_END
