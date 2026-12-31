// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassMaterialProviderPocketWrapper.h>
#import <string.h>
#import <objc/runtime.h>

static char PearsGlassMaterialPocketKey;

@implementation NSGlassMaterialProviderPocketWrapper

- (instancetype)init
{
    return [self initWithGlassMaterialProviderPocket:nil];
}

- (instancetype)initWithGlassMaterialProviderPocket:(id)pocket
{
    self = [super init];
    if (self != nil) {
        memset(_materialProviderPocket, 0, sizeof(_materialProviderPocket));
        // Keep the private provider opaque and optional; associated storage
        // avoids treating the native C++ payload as an Objective-C ivar.
        objc_setAssociatedObject(self, &PearsGlassMaterialPocketKey, pocket,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

@end
