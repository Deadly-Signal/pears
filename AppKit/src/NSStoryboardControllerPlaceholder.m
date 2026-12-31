// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>

@implementation NSStoryboardControllerPlaceholder
- (id)initWithCoder:(id)coder
{
    (void)coder;
    // TODO: Resolve this archived identifier against the owning storyboard scene
    // map; the measured placeholder contract exposes no owner/map linkage yet.
    return [super init];
}
@end
