// SPDX-License-Identifier: MIT
// Verify the public window appearance customization surface is declared.
#import <AppKit/NSWindow.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    SEL appearanceSelector = @selector(appearance);
    SEL effectiveSelector = @selector(effectiveAppearance);
    SEL updateSelector = @selector(effectiveAppearanceDidChange);
    if (appearanceSelector == NULL || effectiveSelector == NULL ||
        updateSelector == NULL ||
        NSWindowDidChangeEffectiveAppearanceNotification == nil)
        return 1;
    return 0;
}
