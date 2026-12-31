// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomView.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSCustomView *custom = [[NSCustomView alloc] initWithFrame:NSMakeRect(2, 3, 40, 50)];
    custom.className = @"NSView";
    if (![custom.className isEqualToString:@"NSView"])
        return 1;
    id instantiated = [custom nibInstantiateWithObjectInstantiator:nil];
    if (![instantiated isKindOfClass:[NSView class]])
        return 2;
    if (!NSEqualRects([instantiated frame], [custom frame]))
        return 3;
    return 0;
}
