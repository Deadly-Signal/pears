// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSampler.h>
#import <AppKit/NSColor.h>

static BOOL handlerCalled;
static NSColor *sampledColor;

int main(void)
{
    NSColorSampler *sampler = [[NSColorSampler alloc] init];
    [sampler showSamplerWithSelectionHandler:^(NSColor *color) {
        handlerCalled = YES;
        sampledColor = color;
    }];
    if (!handlerCalled || sampledColor != nil)
        return 1;
    [sampler stopSampling];
    return 0;
}
