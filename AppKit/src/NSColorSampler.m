// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSampler.h>

@implementation NSColorSampler
- (void)showSamplerWithSelectionHandler:(NSColorSamplerSelectionHandler)handler
{
    // TODO: Connect the privileged screen-sampling service when the window
    // server/XPC endpoint is available. Until then complete synchronously with
    // nil so callers are not left waiting for a callback that cannot arrive.
    if (handler != nil) handler(nil);
}
- (void)stopSampling {}
@end
