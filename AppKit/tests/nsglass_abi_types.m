// SPDX-License-Identifier: MIT
#import <AppKit/NSBackgroundExtensionView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSGlassEffectView.h>
#import <objc/runtime.h>

int main(void)
{
    Ivar backgroundToken = class_getInstanceVariable(
        [NSBackgroundExtensionView class], "observationToken");
    Ivar backgroundEffects = class_getInstanceVariable(
        [NSBackgroundExtensionView class], "effectsView");
    Ivar glassSubvariant = class_getInstanceVariable(
        [NSGlassEffectView class], "_subvariant");
    Ivar glassGroup = class_getInstanceVariable(
        [NSGlassEffectView class], "_groupIdentifier");
    return backgroundToken == NULL || backgroundEffects == NULL ||
                   glassSubvariant == NULL || glassGroup == NULL
               ? 1
               : 0;
}
