// SPDX-License-Identifier: MIT
// Basic named-appearance lookup, matching, and scoped drawing context.
#import <AppKit/NSAppearance.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSAppearance *aqua = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    if (aqua == nil || dark == nil ||
        ![aqua.name isEqualToString:NSAppearanceNameAqua] ||
        ![dark.name isEqualToString:NSAppearanceNameDarkAqua] ||
        [NSAppearance appearanceNamed:@"not an appearance"] != nil)
        return 1;
    NSArray *names = @[NSAppearanceNameAqua, NSAppearanceNameDarkAqua];
    if (![[dark bestMatchFromAppearancesWithNames:names]
            isEqualToString:NSAppearanceNameDarkAqua])
        return 2;
    NSAppearance *previous = [NSAppearance currentDrawingAppearance];
    __block BOOL invoked = NO;
    [dark performAsCurrentDrawingAppearance:^{
        invoked = [NSAppearance currentDrawingAppearance] == dark;
    }];
    if (!invoked || [NSAppearance currentDrawingAppearance] != previous)
        return 3;
    NSView *root = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *child = [[NSView alloc] initWithFrame:NSZeroRect];
    [root addSubview:child];
    root.appearance = dark;
    if (root.effectiveAppearance != dark || child.effectiveAppearance != dark)
        return 4;
    child.appearance = aqua;
    if (child.effectiveAppearance != aqua)
        return 5;
    return 0;
}
