// SPDX-License-Identifier: MIT
// Dynamic NSColor behavior and the no-ivar ABI invariant.
#import <AppKit/NSColor.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <objc/runtime.h>

int main(void)
{
    NSAppearance *light = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    NSAppearance *contrast = [NSAppearance appearanceNamed:
        NSAppearanceNameAccessibilityHighContrastDarkAqua];
    if (light == nil || dark == nil || contrast == nil)
        return 1;
    NSColor *dynamic = [NSColor colorWithName:@"fixture.dynamic" dynamicProvider:
        ^NSColor *(NSAppearance *appearance) {
            return [NSColor colorWithCalibratedRed:
                [appearance.name containsString:@"Dark"] ? 0.8 : 0.2
                green:0.1 blue:0.3 alpha:1.0];
        }];
    if (dynamic == nil ||
        [NSColor colorWithName:@"fixture.dynamic" dynamicProvider:^NSColor *(id a) {
            (void)a; return [NSColor blackColor];
        }] != dynamic ||
        [NSColor colorWithName:nil dynamicProvider:^NSColor *(id a) { (void)a; return nil; }] != nil ||
        [NSColor colorWithName:@"fixture.invalid" dynamicProvider:nil] != nil)
        return 2;
    __block double lightRed = 0.0, darkRed = 0.0, contrastRed = 0.0;
    [light performAsCurrentDrawingAppearance:^{ lightRed = dynamic.redComponent; }];
    [dark performAsCurrentDrawingAppearance:^{ darkRed = dynamic.redComponent; }];
    [contrast performAsCurrentDrawingAppearance:^{
        contrastRed = dynamic.redComponent;
        [light performAsCurrentDrawingAppearance:^{ lightRed = dynamic.redComponent; }];
    }];
    if (lightRed != 0.2 || darkRed != 0.8 || contrastRed != 0.8)
        return 3;
    NSColor *half = [dynamic colorWithAlphaComponent:0.5];
    NSColor *blend = [dynamic blendedColorWithFraction:0.5 ofColor:[NSColor whiteColor]];
    if (half == nil || half.alphaComponent != 0.5 || blend == nil)
        return 4;
    if ([NSColor colorNamed:@"systemBlueColor"] != [NSColor systemBlueColor])
        return 5;
    NSData *encoded = [NSKeyedArchiver archivedDataWithRootObject:
        [NSColor systemGreenColor]];
    NSColor *decoded = encoded == nil ? nil :
        [NSKeyedUnarchiver unarchiveObjectWithData:encoded];
    if (decoded != [NSColor systemGreenColor])
        return 7;
    if (class_getInstanceSize([NSColor class]) != sizeof(void *) ||
        class_getInstanceVariable([NSColor class], "_red") != NULL)
        return 6;
    return 0;
}
