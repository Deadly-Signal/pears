// SPDX-License-Identifier: MIT
// NSControl value mutations must invalidate the visible control.
#import <AppKit/NSControl.h>

@interface DisplayProbeControl : NSControl
@property (nonatomic) NSUInteger invalidationCount;
@end

@implementation DisplayProbeControl
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay)
        self.invalidationCount++;
    [super setNeedsDisplay:needsDisplay];
}
@end

int main(void)
{
    DisplayProbeControl *control =
        [[DisplayProbeControl alloc] initWithFrame:NSZeroRect];
    control.stringValue = @"first";
    if (control.invalidationCount != 1 || ![control.stringValue isEqualToString:@"first"])
        return 1;
    control.objectValue = @"second";
    if (control.invalidationCount != 2 ||
        ![control.objectValue isEqual:@"second"])
        return 2;
    control.stringValue = nil;
    if (control.invalidationCount != 3 || control.stringValue.length != 0)
        return 3;
    return 0;
}
