// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>

@implementation NSStoryboardControllerPlaceholder
- (id)initWithCoder:(id)coder
{
    (void)coder;
    // TODO: Resolve archived identifiers after the owning-scene linkage is known.
    return [super init];
}
@end
