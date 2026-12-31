// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSampler.h>

@implementation NSColorSampler
- (void)showSamplerWithSelectionHandler:(NSColorSamplerSelectionHandler)handler
{
    // TODO: Connect the privileged screen-sampling service when available.
    // Complete requests with nil meanwhile rather than leaving callers hung.
    if (handler != nil) handler(nil);
}
- (void)stopSampling {}
@end
