// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>

@implementation NSStoryboardControllerPlaceholder
- (id)initWithCoder:(id)coder
{
    (void)coder;
    // TODO: Resolve the archived controller identifier only after storyboard
    // scene ownership and the placeholder-to-controller linkage are measured.
    return [super init];
}
@end
