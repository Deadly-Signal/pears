// SPDX-License-Identifier: MIT
// Focused NSButton title storage and presentation-state fixture.
#import <AppKit/NSButton.h>
#import <Foundation/NSAttributedString.h>

int main(void)
{
    NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
    if (button == nil || !button.isBordered || button.isTransparent)
        return 1;

    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"Styled"];
    button.attributedTitle = styled;
    if (![button.title isEqualToString:@"Styled"] ||
        ![button.attributedTitle.string isEqualToString:@"Styled"])
        return 2;
    button.title = @"Plain";
    if (![button.title isEqualToString:@"Plain"] ||
        ![button.attributedTitle.string isEqualToString:@"Plain"])
        return 3;

    button.attributedAlternateTitle = styled;
    if (![button.alternateTitle isEqualToString:@"Styled"] ||
        ![button.attributedAlternateTitle.string isEqualToString:@"Styled"])
        return 4;
    button.alternateTitle = @"Alternate";
    if (![button.attributedAlternateTitle.string isEqualToString:@"Alternate"])
        return 5;

    button.transparent = YES;
    if (!button.isTransparent)
        return 6;
    button.bordered = NO;
    if (button.isBordered)
        return 7;
    button.transparent = NO;
    if (button.isTransparent)
        return 8;
    return 0;
}
