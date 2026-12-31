// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@interface NSGlassMaterialProviderPocketWrapper : NSObject {
@private
    unsigned char _materialProviderPocket[32]; // Tahoe offset 0x8, size 0x20
}
- (instancetype)initWithGlassMaterialProviderPocket:(id)pocket;
@end
