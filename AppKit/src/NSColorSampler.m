// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSampler.h>

@implementation NSColorSampler
- (void)showSamplerWithSelectionHandler:(NSColorSamplerSelectionHandler)handler
{
    // TODO: Screen sampling requires the ColorSampler XPC service, unavailable in this framework.
    if (handler != nil) handler(nil);
}
- (void)stopSampling {}
@end
