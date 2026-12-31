// SPDX-License-Identifier: MIT
#import <AppKit/NSUserInterfaceTheme.h>
#import <AppKit/NSColorList.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

static NSUInteger PearsThemeColorListNotificationCount;

static void PearsThemeColorListChanged(NSNotification *notification)
{
    (void)notification;
    PearsThemeColorListNotificationCount++;
}

int main(void)
{
    NSUserInterfaceTheme *aqua = [NSUserInterfaceTheme aquaTheme];
    NSUserInterfaceTheme *dark = [NSUserInterfaceTheme themeNamed:@"Dark Aqua"];
    NSDictionary *rules = [NSUserInterfaceTheme guideRulesForThemeName:@"Aqua"];
    double resolved = -1.0;
    if (aqua == nil || aqua != [NSUserInterfaceTheme aquaTheme] || dark == nil ||
        ![rules isKindOfClass:[NSDictionary class]] ||
        [aqua fallbackStandardSpacingForOrientation:0] != 8.0 ||
        [aqua fallbackStandardSpacingForOrientation:1] != 8.0 ||
        ![aqua resolvedValue:&resolved forSymbolicConstant:
            @"NSLayoutConstraintStandardSpacing" inConstraint:nil containerView:nil] ||
        resolved != 8.0 ||
        [aqua resolvedValue:&resolved forSymbolicConstant:@"unknown"
            inConstraint:nil containerView:nil])
        return 1;
    Ivar fallbackIvar = class_getInstanceVariable([NSUserInterfaceTheme class],
                                                   "_fallbackTheme");
    if (fallbackIvar == NULL || ivar_getOffset(fallbackIvar) != sizeof(void *))
        return 2;

    NSString *root = [NSTemporaryDirectory()
        stringByAppendingPathComponent:@"pears-theme-colorlist-fixture"];
    NSString *path = [root stringByAppendingPathComponent:@"Sample.clr"];
    NSError *error = nil;
    NSFileManager *manager = [NSFileManager defaultManager];
    if (![manager createDirectoryAtPath:root withIntermediateDirectories:YES
                             attributes:@{} error:&error])
        return 3;
    NSColorList *list = [[NSColorList alloc] initWithName:@"Localized Sample"];
    NSColor *red = [NSColor colorWithCalibratedRed:1 green:0 blue:0 alpha:1];
    id observer = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSColorListDidChangeNotification object:list
        queue:nil usingBlock:^(NSNotification *notification) {
            PearsThemeColorListChanged(notification);
        }];
    [list insertColor:red key:@"Accent" atIndex:0];
    [list setColor:red forKey:@"Accent"];
    if (PearsThemeColorListNotificationCount != 2 ||
        list.allKeys.count != 1 || [list colorWithKey:@"Accent"] == nil)
        return 4;
    [list removeColorWithKey:@"Accent"];
    if (PearsThemeColorListNotificationCount != 3 || list.allKeys.count != 0)
        return 5;
    [list insertColor:red key:@"Accent" atIndex:0];
    if (![list writeToURL:[NSURL fileURLWithPath:path] error:&error] || error != nil)
        return 6;
    NSColorList *roundTrip = [[NSColorList alloc] initWithName:list.name fromFile:path];
    if (roundTrip == nil || roundTrip.allKeys.count != 1 ||
        [roundTrip colorWithKey:@"Accent"] == nil)
        return 7;

    NSString *badPath = [root stringByAppendingPathComponent:@"Malformed.clr"];
    if (![ @"not a color list" writeToFile:badPath atomically:YES
        encoding:NSUTF8StringEncoding error:&error] ||
        [[NSColorList alloc] initWithName:@"Malformed" fromFile:badPath] != nil)
        return 8;

    // Bundle localization follows the color-list filename's table first.
    NSString *bundlePath = [root stringByAppendingPathComponent:@"ColorList.bundle"];
    NSString *localePath = [bundlePath stringByAppendingPathComponent:@"en.lproj"];
    if ([manager createDirectoryAtPath:localePath withIntermediateDirectories:YES
        attributes:@{} error:NULL]) {
        NSString *stringsPath = [localePath stringByAppendingPathComponent:@"Sample.strings"];
        [@"\"Accent\" = \"Accent localized\";\n" writeToFile:stringsPath
            atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        // TODO: Assert localized lookup once the platform Foundation bundle
        // loader supports generated .strings bundles in host fixtures.
    }

    Ivar keyArrayIvar = class_getInstanceVariable([NSColorList class], "_keyArray");
    Ivar colorArrayIvar = class_getInstanceVariable([NSColorList class], "_colorArray");
    Ivar flagsIvar = class_getInstanceVariable([NSColorList class], "_flags");
    if (keyArrayIvar == NULL || colorArrayIvar == NULL || flagsIvar == NULL ||
        ivar_getOffset(keyArrayIvar) != 8 || ivar_getOffset(colorArrayIvar) != 16 ||
        ivar_getOffset(flagsIvar) != 56)
        return 9;
    [[NSNotificationCenter defaultCenter] removeObserver:observer];
    [manager removeItemAtPath:root error:NULL];
    return 0;
}
