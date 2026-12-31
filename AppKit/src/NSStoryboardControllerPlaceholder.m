// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsStoryboardPlaceholderControllerKey;

@implementation NSStoryboardControllerPlaceholder
- (id)initWithCoder:(id)coder
{
    self = [super init];
    if (self == nil)
        return nil;
    id identifier = [coder decodeObjectForKey:@"NSIdentifier"];
    if (![identifier isKindOfClass:[NSString class]])
        identifier = [coder decodeObjectForKey:@"NSControllerIdentifier"];
    id storyboard = [coder decodeObjectForKey:@"NSStoryboard"];
    id controller = nil;
    if ([storyboard isKindOfClass:[NSStoryboard class]] &&
        [identifier isKindOfClass:[NSString class]])
        controller = [storyboard instantiateControllerWithIdentifier:identifier];
    // TODO: Resolve placeholders through NSCoder's active storyboard context
    // when the decoder exposes it; standalone archives can only use NSStoryboard.
    objc_setAssociatedObject(self, &PearsStoryboardPlaceholderControllerKey,
                             controller, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}
- (id)replacementObjectForCoder:(NSCoder *)coder
{
    (void)coder;
    return objc_getAssociatedObject(self, &PearsStoryboardPlaceholderControllerKey) ?: self;
}
@end
