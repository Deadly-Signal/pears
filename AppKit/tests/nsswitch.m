// SPDX-License-Identifier: MIT
#import <AppKit/NSSwitch.h>

int main(void)
{
    NSSwitch *control = [[NSSwitch alloc] initWithFrame:NSZeroRect];
    if (control.state != 0)
        return 1;
    control.state = 1;
    if (![control.accessibilityValue boolValue])
        return 2;
    [control performClick:nil];
    return control.state == 0 ? 0 : 3;
}
