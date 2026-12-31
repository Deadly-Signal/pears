// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>
#import <AppKit/NSGlassView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSKeyedArchiver.h>
#import <objc/runtime.h>

static BOOL PearsIvarOffset(Class cls, const char *name, ptrdiff_t expected)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    return ivar != NULL && ivar_getOffset(ivar) == expected;
}

int main(void)
{
    if (!PearsIvarOffset([NSVisualEffectView class], "_material", 0x228) ||
        !PearsIvarOffset([NSGlassEffectView class], "_variant", 0x218) ||
        !PearsIvarOffset([NSGlassEffectView class], "_contentView", 0x288) ||
        !PearsIvarOffset([NSGlassEffectContainerView class], "_smoothness", 0x218) ||
        !PearsIvarOffset([NSGlassEffectContainerView class], "_contentView", 0x240))
        return 1;

    NSVisualEffectView *view =
        [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, 64, 32)];
    if (view.material != NSVisualEffectMaterialAppearanceBased ||
        view.blendingMode != NSVisualEffectBlendingModeBehindWindow ||
        view.state != NSVisualEffectStateFollowsWindowActiveState)
        return 2;
    view.material = (NSVisualEffectMaterial)999;
    view.blendingMode = (NSVisualEffectBlendingMode)999;
    view.state = (NSVisualEffectState)999;
    if (view.material != NSVisualEffectMaterialAppearanceBased ||
        view.blendingMode != NSVisualEffectBlendingModeBehindWindow ||
        view.state != NSVisualEffectStateFollowsWindowActiveState)
        return 3;

    view.state = NSVisualEffectStateActive;
    view.emphasized = YES;
    NSColor *activeColor = [view _currentFillColor];
    view.state = NSVisualEffectStateInactive;
    NSColor *inactiveColor = [view _currentFillColor];
    if (!view.isEmphasized || activeColor == nil || inactiveColor == nil)
        return 4;
    view.state = NSVisualEffectStateFollowsWindowActiveState;

    NSAppearance *dark = [NSAppearance appearanceNamed:@"NSAppearanceNameDarkAqua"];
    NSAppearance *aqua = [NSAppearance appearanceNamed:@"NSAppearanceNameAqua"];
    if (dark != nil) {
        view.appearance = dark;
        if (view.interiorBackgroundStyle != 1)
            return 5;
    }
    if (aqua != nil) {
        view.appearance = aqua;
        if (view.interiorBackgroundStyle != 0)
            return 6;
    }
    NSImage *mask = [[NSImage alloc] initWithSize:NSMakeSize(4, 4)];
    view.maskImage = mask;
    if (view.maskImage != mask)
        return 7;
    view.maskImage = nil;
    [view drawRect:view.bounds]; // Must be safe without a graphics context.

    NSData *archive = [NSKeyedArchiver archivedDataWithRootObject:view];
    NSVisualEffectView *copy =
        [NSKeyedUnarchiver unarchiveObjectWithData:archive];
    if (copy == nil || copy.state != view.state ||
        copy.material != view.material || copy.maskImage != nil)
        return 8;

    NSGlassEffectView *glass =
        [[NSGlassView alloc] initWithFrame:NSMakeRect(0, 0, 30, 20)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    glass.contentView = content;
    glass.cornerRadius = 9;
    glass.style = 2;
    [glass layout];
    if (content.superview != glass || glass.cornerRadius != 9)
        return 9;

    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:
            NSMakeRect(0, 0, 80, 40)];
    NSView *containerContent = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = containerContent;
    [containerContent addSubview:glass];
    container.spacing = 6;
    if (glass._enclosingGlassEffectContainerView != container ||
        container.contentView != containerContent || container.spacing != 6)
        return 10;
    return 0;
}
