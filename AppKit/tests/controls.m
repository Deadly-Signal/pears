// SPDX-License-Identifier: MIT
// Cross-link NSControl value/target state and NSButton properties.
#import <AppKit/NSButton.h>

@interface PearsControlTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end

@implementation PearsControlTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSControl *control = [[NSControl alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    PearsControlTarget *target = [[PearsControlTarget alloc] init];
    if (control == nil || !control.isEnabled)
        return 1;
    control.target = target;
    control.action = @selector(activate:);
    control.tag = 73;
    control.stringValue = @"desktop";
    if (control.target != target || control.tag != 73 ||
        ![control.stringValue isEqualToString:@"desktop"])
        return 2;

    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 80, 24)];
    button.target = target;
    button.action = @selector(activate:);
    button.title = @"Open";
    button.state = 1;
    if (button == nil || !button.isBordered || button.state != 1 ||
        ![button.title isEqualToString:@"Open"])
        return 3;
    [button performClick:nil];
    if (target.calls != 1)
        return 4;

    [button mouseDown:nil];
    if (target.calls != 2)
        return 5;

    button.enabled = NO;
    [button performClick:nil];
    [button mouseDown:nil];
    return target.calls == 2 ? 0 : 6;
}
