// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>

static NSUInteger notificationCount;

static BOOL ColorMatches(NSColor *color, double red, double green, double blue)
{
    return color != nil && color.redComponent == red &&
           color.greenComponent == green && color.blueComponent == blue;
}

static BOOL CloseEnough(double left, double right)
{
    return left > right - 0.00001 && left < right + 0.00001;
}

int main(void)
{
    NSString *name = @"Pears NSColorList Fixture";
    NSString *path = @"/tmp/pears-nscolorlist-fixture.clr";
    NSColorList *list = [[NSColorList alloc] initWithName:name];
    NSColor *red = [NSColor colorWithCalibratedRed:1.0 green:0.0 blue:0.0 alpha:0.375];
    NSColor *blue = [NSColor colorWithCalibratedRed:0.0 green:0.0 blue:1.0 alpha:1.0];
    id observer = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSColorListDidChangeNotification object:list
        queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            notificationCount++;
        }];
    if (list == nil || !list.isEditable || list.allKeys.count != 0)
        return 1;

    [list insertColor:red key:@"Accent" atIndex:0];
    [list insertColor:blue key:@"Background" atIndex:1];
    [list setColor:blue forKey:@"Accent"];
    if (notificationCount != 3 || [list _count] != 2 ||
        ![[list _nameAtIndex:0] isEqualToString:@"Accent"] ||
        !ColorMatches([list _colorAtIndex:1], 0.0, 0.0, 1.0) ||
        [list _nameAtIndex:2] != nil || [list _colorAtIndex:2] != nil)
        return 9;
    if (list.allKeys.count != 2 ||
        ![list.allKeys[0] isEqualToString:@"Accent"] ||
        !ColorMatches([list colorWithKey:@"Accent"], 0.0, 0.0, 1.0))
        return 2;

    NSColorList *nameConflict = [[NSColorList alloc]
        initWithName:@"Pears NSColorList Conflict"];
    if ([list _rename:@"not the current name" as:@"Renamed"] ||
        [list _rename:name as:name] != 1 ||
        [list _rename:name as:nameConflict.name] ||
        ![list.name isEqualToString:name] ||
        [NSColorList colorListNamed:name] != nil)
        return 12;

    // Exercise the private Tahoe notificationsDisabled bit without changing
    // NSColorList's public API or instance layout.
    Ivar flagsIvar = class_getInstanceVariable([NSColorList class], "_flags");
    if (flagsIvar == NULL)
        return 10;
    unsigned char *flags = (unsigned char *)(__bridge void *)list +
        ivar_getOffset(flagsIvar);
    flags[0] |= (1U << 5);
    [list setColor:red forKey:@"Accent"];
    if (notificationCount != 3 ||
        !ColorMatches([list colorWithKey:@"Accent"], 1.0, 0.0, 0.0))
        return 11;
    flags[0] &= (unsigned char)~(1U << 5);

    [list insertColor:red key:@"Background" atIndex:0];
    if (![list.allKeys[0] isEqualToString:@"Background"] ||
        !ColorMatches([list colorWithKey:@"Background"], 1.0, 0.0, 0.0) ||
        ![[list _nameAtIndex:1] isEqualToString:@"Accent"] ||
        !ColorMatches([list _colorAtIndex:0], 1.0, 0.0, 0.0) ||
        notificationCount != 4)
        return 3;
    [list removeColorWithKey:@"Accent"];
    if (list.allKeys.count != 1 || [list colorWithKey:@"Accent"] != nil ||
        notificationCount != 5)
        return 4;

    NSError *error = nil;
    if (![list writeToURL:[NSURL fileURLWithPath:path] error:&error] || error != nil)
        return 5;
    NSColorList *loaded = [[NSColorList alloc] initWithName:name fromFile:path];
    if (loaded == nil || loaded.allKeys.count != 1 ||
        ![loaded.allKeys[0] isEqualToString:@"Background"] ||
        !ColorMatches([loaded colorWithKey:@"Background"], 1.0, 0.0, 0.0) ||
        !CloseEnough([loaded colorWithKey:@"Background"].alphaComponent, 0.375) ||
        [NSColorList colorListNamed:name] != nil)
        return 6;

    NSString *legacyPath = @"/tmp/pears-nscolorlist-legacy-fixture.clr";
    NSString *legacyFile = @"2\n0 0.25 0.5 0.75 1 Accent\n"
        @"0 0 0 1 0.5 \"Deep Blue\"\n";
    if (![legacyFile writeToFile:legacyPath atomically:YES
                        encoding:NSUTF8StringEncoding error:&error])
        return 7;
    NSColorList *legacy = [[NSColorList alloc]
        initWithName:@"Pears Legacy Fixture" fromFile:legacyPath];
    if (legacy == nil || legacy.allKeys.count != 2 ||
        ![legacy.allKeys[0] isEqualToString:@"Accent"] ||
        ![legacy.allKeys[1] isEqualToString:@"Deep Blue"] ||
        !ColorMatches([legacy colorWithKey:@"Accent"], 0.25, 0.5, 0.75) ||
        [NSColorList colorListNamed:@"Pears Legacy Fixture"] != nil)
        return 8;

    NSString *registeredName = @"Pears NSColorList Registered Rename";
    NSColorList *registered = [[NSColorList alloc] initWithName:registeredName];
    if (![registered writeToURL:nil error:&error] || error != nil ||
        [NSColorList colorListNamed:registeredName] != registered ||
        ![registered _rename:registeredName as:@"Pears NSColorList Renamed"] ||
        [NSColorList colorListNamed:registeredName] != nil ||
        [NSColorList colorListNamed:@"Pears NSColorList Renamed"] != registered)
        return 13;
    [registered removeFile];

    [loaded removeFile];
    [[NSFileManager defaultManager] removeItemAtPath:legacyPath error:NULL];
    [[NSNotificationCenter defaultCenter] removeObserver:observer];
    return 0;
}
