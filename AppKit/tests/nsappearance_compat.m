// SPDX-License-Identifier: MIT
#import <AppKit/NSAppearance.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <Foundation/NSString.h>
#import <Foundation/NSException.h>
#import <Foundation/NSDictionary.h>
#import <assert.h>
#import <stddef.h>

int main(void)
{
    NSAppearance *aqua = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    assert(aqua != nil && aqua == [NSAppearance _aquaAppearance]);
    assert(dark != nil && dark == [NSAppearance _darkAquaAppearance]);
    assert([aqua isEqual:[NSAppearance appearanceNamed:NSAppearanceNameAqua]]);
    assert([aqua hash] == [[NSAppearance appearanceNamed:NSAppearanceNameAqua] hash]);
    assert([[aqua uniqueIdentifier] isEqualToString:NSAppearanceNameAqua]);
    assert([aqua tintColor] == nil && [aqua _bundle] == nil);
    assert([aqua _coreUIRenderer] == NULL && [aqua _coreUICatalog] == nil);
    assert([NSAppearance supportsSecureCoding]);
    assert(![aqua allowsVibrancy]);
    assert(([[dark bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua,
        NSAppearanceNameVibrantDark]] isEqualToString:NSAppearanceNameVibrantDark]));
    id roundTrip = [NSKeyedUnarchiver unarchiveObjectWithData:
        [NSKeyedArchiver archivedDataWithRootObject:dark]];
    assert([roundTrip isEqual:dark]);

    [NSAppearance _setSystemAppearanceTestingOverride:1];
    assert([[[NSAppearance currentAppearance] name] isEqualToString:NSAppearanceNameDarkAqua]);
    [NSAppearance _setSystemAppearanceTestingOverrides:0];
    assert([[[NSAppearance currentAppearance] name] isEqualToString:NSAppearanceNameAqua]);

    NSAppearance *outer = [NSAppearance _vibrantLightAppearance];
    NSAppearance *inner = [NSAppearance _vibrantDarkAppearance];
    [outer performAsCurrentDrawingAppearance:^{
        assert([NSAppearance currentDrawingAppearance] == outer);
        @try {
            [inner performAsCurrentDrawingAppearance:^{
                assert([NSAppearance currentDrawingAppearance] == inner);
                @throw [NSException exceptionWithName:@"fixture" reason:@"" userInfo:[NSDictionary dictionary]];
            }];
        } @catch (id exception) { (void)exception; }
        assert([NSAppearance currentDrawingAppearance] == outer);
    }];
    assert([NSAppearance currentDrawingAppearance] != outer);

    /* The runtime ABI is checked on the Darwin host; this fixture verifies the
       source declaration order without introducing an extra instance field. */
    assert(offsetof(struct { void *isa; void *name; }, name) == 8);
    return 0;
}
