// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
// Each Swift value occupies 0x20 bytes in the measured Tahoe Objective-C layout.
typedef struct { void *words[4]; } PearsGlassMaterialValueStorage;
@interface _NSGlassEffectViewMaterialContext : NSObject <NSCopying> {
@private
    PearsGlassMaterialValueStorage _style;
    PearsGlassMaterialValueStorage _material;
}
@property (nonatomic, strong) id style;
@property (nonatomic, strong) id material;
- (instancetype)initWithMaterial:(id)material style:(id)style;
@end
