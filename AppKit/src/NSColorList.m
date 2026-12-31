// SPDX-License-Identifier: MIT
#import <AppKit/NSColorList.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSPropertyListSerialization.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSException.h>
#import <Foundation/NSScanner.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <dlfcn.h>
#import <CoreFoundation/CoreFoundation.h>

NSString * const NSColorListDidChangeNotification =
    @"NSColorListDidChangeNotification";
static NSString * const PearsColorListErrorDomain = @"NSColorListErrorDomain";
static NSMutableDictionary *PearsColorListsByName;
static NSMutableArray *PearsRegisteredColorLists;
static NSMutableDictionary *PearsDeviceColorLists;
static BOOL PearsColorListCatalogsLoaded;
static NSMutableArray *PearsCatalogColorLists;
static BOOL PearsColorSyncObserverRegistered;

static void PearsColorListCatalogsChanged(CFNotificationCenterRef center,
    void *observer, CFStringRef name, const void *object, CFDictionaryRef info)
{
    (void)center;
    (void)observer;
    (void)name;
    (void)object;
    (void)info;
    @synchronized([NSColorList class]) {
        PearsColorListCatalogsLoaded = NO;
    }
}

static void PearsRegisterColorSyncObserver(void)
{
    if (PearsColorSyncObserverRegistered)
        return;
    CFStringRef *notification =
        (CFStringRef *)dlsym(RTLD_DEFAULT, "kColorSyncDeviceRegisteredNotification");
    CFStringRef *profilesNotification =
        (CFStringRef *)dlsym(RTLD_DEFAULT, "kColorSyncDeviceProfilesNotification");
    if (notification == NULL && profilesNotification == NULL)
        return;
    CFNotificationCenterRef center = CFNotificationCenterGetDistributedCenter();
    if (center == NULL)
        return;
    if (notification != NULL && *notification != NULL)
        CFNotificationCenterAddObserver(center, NULL,
            PearsColorListCatalogsChanged, *notification, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    if (profilesNotification != NULL && *profilesNotification != NULL)
        CFNotificationCenterAddObserver(center, NULL,
            PearsColorListCatalogsChanged, *profilesNotification, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    PearsColorSyncObserverRegistered = YES;
}

static void PearsColorListSetError(NSError **error, NSInteger code,
                                   NSString *description)
{
    if (error == NULL)
        return;
    *error = [NSError errorWithDomain:PearsColorListErrorDomain code:code
                             userInfo:@{NSLocalizedDescriptionKey: description}];
}

static NSArray *PearsColorListEncodedColors(NSColorList *list)
{
    NSMutableArray *records = [[NSMutableArray alloc] init];
    for (NSString *key in list.allKeys) {
        NSColor *color = [list colorWithKey:key];
        if (color == nil)
            continue;
        [records addObject:@{
            @"key": key,
            // Preserve pattern images and native ICC components in keyed
            // archives; scalar fields remain for compatible plist readers.
            @"color": color,
            @"red": @(color.redComponent),
            @"green": @(color.greenComponent),
            @"blue": @(color.blueComponent),
            @"alpha": @(color.alphaComponent)
        }];
    }
    return records;
}

// Tahoe's legacy Release Two parser reads a count line followed by rows with
// a color constructor tag, four float components, and the key name. This
// reader accepts the calibrated RGBA constructor (tag 0) and rejects formats
// whose component semantics are not represented by NSColor in this slice.
static BOOL PearsColorListParseReleaseTwo(NSString *contents,
                                          NSArray **outKeys,
                                          NSArray **outColors)
{
    if (contents.length == 0)
        return NO;
    NSArray<NSString *> *lines = [contents componentsSeparatedByString:@"\n"];
    NSUInteger headerIndex = NSNotFound;
    NSInteger declaredCount = 0;
    NSCharacterSet *whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    for (NSUInteger index = 0; index < lines.count; index++) {
        NSString *line = [lines[index] stringByTrimmingCharactersInSet:whitespace];
        if (line.length == 0)
            continue;
        NSScanner *scanner = [NSScanner scannerWithString:line];
        if (![scanner scanInteger:&declaredCount] || !scanner.isAtEnd ||
            declaredCount <= 0 || (NSUInteger)declaredCount > lines.count)
            return NO;
        headerIndex = index;
        break;
    }
    if (headerIndex == NSNotFound)
        return NO;

    NSMutableArray *keys = [[NSMutableArray alloc] initWithCapacity:
        (NSUInteger)declaredCount];
    NSMutableArray *colors = [[NSMutableArray alloc] initWithCapacity:
        (NSUInteger)declaredCount];
    for (NSUInteger index = headerIndex + 1; index < lines.count; index++) {
        NSString *line = [lines[index] stringByTrimmingCharactersInSet:whitespace];
        if (line.length == 0)
            continue;
        NSScanner *scanner = [NSScanner scannerWithString:line];
        NSInteger constructor = -1;
        double red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0;
        if (![scanner scanInteger:&constructor] ||
            ![scanner scanDouble:&red] || ![scanner scanDouble:&green] ||
            ![scanner scanDouble:&blue] || ![scanner scanDouble:&alpha] ||
            constructor < 0 || constructor > 1 || !isfinite(red) ||
            !isfinite(green) ||
            !isfinite(blue) || !isfinite(alpha))
            return NO;

        NSUInteger keyStart = scanner.scanLocation;
        NSString *key = [[line substringFromIndex:keyStart]
            stringByTrimmingCharactersInSet:whitespace];
        if (key.length >= 2 && [key hasPrefix:@"\""] && [key hasSuffix:@"\""])
            key = [key substringWithRange:NSMakeRange(1, key.length - 2)];
        if (key.length == 0 || [keys containsObject:key])
            return NO;
        [keys addObject:[key copy]];
        NSColor *color = constructor == 0
            ? [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:alpha]
            : [NSColor colorWithDeviceRed:red green:green blue:blue alpha:alpha];
        if (color == nil)
            return NO;
        [colors addObject:color];
        if (keys.count > (NSUInteger)declaredCount)
            return NO;
    }
    if (keys.count != (NSUInteger)declaredCount)
        return NO;
    if (outKeys != NULL)
        *outKeys = keys;
    if (outColors != NULL)
        *outColors = colors;
    return YES;
}

// Accept simple catalog exports as ordered "key,red,green,blue[,alpha]"
// rows. Headers and comments are ignored; malformed data rejects the whole file.
static BOOL PearsColorListParseCatalog(NSString *contents,
                                       NSArray **outKeys, NSArray **outColors)
{
    NSMutableArray *keys = [[NSMutableArray alloc] init];
    NSMutableArray *colors = [[NSMutableArray alloc] init];
    NSCharacterSet *whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    for (NSString *rawLine in [contents componentsSeparatedByString:@"\n"]) {
        NSString *line = [rawLine stringByTrimmingCharactersInSet:whitespace];
        if (line.length == 0 || [line hasPrefix:@"#"])
            continue;
        // Catalogs shipped by color tools commonly use comma, tab, or
        // whitespace-delimited records.  Keep the first field as the key and
        // accept either RGB or RGBA numeric tails.
        NSArray *fields;
        if ([line containsString:@","])
            fields = [line componentsSeparatedByString:@","];
        else if ([line containsString:@"\t"])
            fields = [line componentsSeparatedByString:@"\t"];
        else
            fields = [line componentsSeparatedByCharactersInSet:whitespace];
        NSMutableArray *normalizedFields = [[NSMutableArray alloc] init];
        for (NSString *field in fields) {
            NSString *trimmed = [field stringByTrimmingCharactersInSet:whitespace];
            if (trimmed.length > 0)
                [normalizedFields addObject:trimmed];
        }
        fields = normalizedFields;
        if (fields.count == 0)
            continue;
        if (fields.count < 4 || fields.count > 5) {
            // A textual header is allowed, but a numeric-looking malformed
            // record must not silently disappear from an otherwise valid file.
            if (fields.count > 1) {
                NSScanner *firstNumber =
                    [NSScanner scannerWithString:fields[1]];
                double ignored = 0.0;
                if ([firstNumber scanDouble:&ignored])
                    return NO;
            }
            continue;
        }
        NSString *key = [fields[0] stringByTrimmingCharactersInSet:whitespace];
        if (key.length == 0 || [keys containsObject:key])
            return NO;
        double components[4] = {0.0, 0.0, 0.0, 1.0};
        for (NSUInteger index = 1; index < fields.count; index++) {
            NSScanner *scanner = [NSScanner scannerWithString:
                [fields[index] stringByTrimmingCharactersInSet:whitespace]];
            if (![scanner scanDouble:&components[index - 1]] || !scanner.isAtEnd ||
                !isfinite(components[index - 1]))
                return NO;
        }
        [keys addObject:[key copy]];
        [colors addObject:[NSColor colorWithCalibratedRed:components[0]
            green:components[1] blue:components[2] alpha:components[3]]];
    }
    if (keys.count == 0)
        return NO;
    if (outKeys != NULL) *outKeys = keys;
    if (outColors != NULL) *outColors = colors;
    return YES;
}

@interface NSColorList ()
- (BOOL)pearsInstallPropertyList:(id)propertyList;
- (NSString *)_localizedKeyFromBundleStringFileForKey:(NSString *)key;
- (NSString *)_localizedNameForColorWithName:(NSString *)name;
@end

static void PearsRegisterColorList(NSColorList *list)
{
    @synchronized([NSColorList class]) {
        NSColorList *existing = PearsColorListsByName[list.name];
        if (existing == list)
            return;
        if (existing != nil)
            [PearsRegisteredColorLists removeObjectIdenticalTo:existing];
        PearsColorListsByName[list.name] = list;
        [PearsRegisteredColorLists addObject:list];
    }
}

static void PearsLoadColorListCatalogs(void)
{
    // Catalogs can live beside user lists or inside the framework's bundle.
    PearsRegisterColorSyncObserver();
    @synchronized([NSColorList class]) {
        if (PearsColorListCatalogsLoaded)
            return;
        PearsColorListCatalogsLoaded = YES;
        for (NSColorList *oldCatalog in PearsCatalogColorLists)
            if (PearsColorListsByName[oldCatalog.name] == oldCatalog) {
                [PearsColorListsByName removeObjectForKey:oldCatalog.name];
                [PearsRegisteredColorLists removeObjectIdenticalTo:oldCatalog];
            }
        [PearsCatalogColorLists removeAllObjects];
    }

    NSFileManager *manager = [NSFileManager defaultManager];
    NSArray<NSURL *> *libraries = [manager URLsForDirectory:NSLibraryDirectory
        inDomains:NSUserDomainMask | NSLocalDomainMask | NSSystemDomainMask];
    NSMutableArray<NSString *> *directories = [[NSMutableArray alloc] init];
    for (NSURL *library in libraries) {
        NSString *directory = [library.path stringByAppendingPathComponent:@"Colors"];
        [directories addObject:directory];
        [directories addObject:[directory
            stringByAppendingPathComponent:@"ColorList.bundle/Contents/Resources"]];
        [directories addObject:[directory
            stringByAppendingPathComponent:@"ColorList.bundle"]];
        [directories addObject:[library.path
            stringByAppendingPathComponent:@"ColorList.bundle/Contents/Resources"]];
    }
    for (NSString *directory in directories) {
        NSError *error = nil;
        NSArray<NSString *> *entries =
            [manager contentsOfDirectoryAtPath:directory error:&error];
        if (entries == nil)
            continue;
        for (NSString *entry in entries) {
            NSString *extension = entry.pathExtension.lowercaseString;
            if (![extension isEqualToString:@"clr"] &&
                ![extension isEqualToString:@"plist"])
                continue;
            NSString *path = [directory stringByAppendingPathComponent:entry];
            NSString *name = [entry stringByDeletingPathExtension];
            NSColorList *list = [[NSColorList alloc] initWithName:name
                fromFile:path];
            if (list != nil) {
                PearsRegisterColorList(list);
                @synchronized([NSColorList class]) {
                    [PearsCatalogColorLists addObject:list];
                }
            }
        }
    }
}

@implementation NSColorList

- (NSString *)_localizedKeyFromBundleStringFileForKey:(NSString *)key
{
    if (key.length == 0 || _fileName.length == 0)
        return key;
    NSString *directory = [_fileName stringByDeletingLastPathComponent];
    NSBundle *bundle = nil;
    for (NSString *candidate in @[directory,
            [directory stringByAppendingPathComponent:@"ColorList.bundle"]]) {
        bundle = [NSBundle bundleWithPath:candidate];
        if (bundle != nil)
            break;
    }
    if (bundle == nil) {
        NSString *resourcePath = [directory
            stringByAppendingPathComponent:@"Contents/Resources"];
        bundle = [NSBundle bundleWithPath:resourcePath];
    }
    if (bundle == nil)
        return key;
    SEL lookup = @selector(localizedStringForKey:value:table:);
    if (![bundle respondsToSelector:lookup])
        return key;
    NSMutableArray<NSString *> *tables = [[NSMutableArray alloc] init];
    NSString *base = [[_fileName lastPathComponent] stringByDeletingPathExtension];
    if (base.length > 0)
        [tables addObject:base];
    [tables addObjectsFromArray:@[@"ColorList", @"InfoPlist"]];
    for (NSString *table in tables) {
        NSString *localized = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
            bundle, lookup, key, key, table);
        if ([localized isKindOfClass:[NSString class]] &&
            localized.length > 0 && ![localized isEqualToString:key])
            return localized;
    }
    // TODO: Resolve localized strings from CoreUI .car color-list catalogs.
    return key;
}

- (NSString *)_localizedNameForColorWithName:(NSString *)name
{
    return [self _localizedKeyFromBundleStringFileForKey:name];
}

- (void)pearsDidChange
{
    // Tahoe's _changed: returns immediately when notifications are disabled.
    // Keep that early-return behavior: the caller owns dirty-state updates.
    if (_flags.notificationsDisabled)
        return;
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSColorListDidChangeNotification object:self];
}

- (BOOL)pearsInstallPropertyList:(id)propertyList
{
    if (![propertyList isKindOfClass:[NSDictionary class]])
        return NO;
    NSDictionary *dictionary = propertyList;
    id records = dictionary[@"colors"];
    if (records == nil)
        records = dictionary[@"NSColorListColors"] ?: dictionary[@"ColorList"];
    if ([records isKindOfClass:[NSDictionary class]]) {
        NSDictionary *namedColors = records;
        NSMutableArray *orderedRecords = [[NSMutableArray alloc] init];
        for (NSString *key in [[namedColors allKeys] sortedArrayUsingSelector:
                @selector(compare:)]) {
            id value = namedColors[key];
            NSArray *rgba = nil;
            if ([value isKindOfClass:[NSArray class]]) {
                rgba = value;
            } else if ([value isKindOfClass:[NSDictionary class]]) {
                id components = value[@"components"] ?: value[@"rgba"];
                if ([components isKindOfClass:[NSArray class]])
                    rgba = components;
                else if ([value[@"catalog"] isKindOfClass:[NSString class]] &&
                         [value[@"color"] isKindOfClass:[NSString class]]) {
                    NSColor *catalogColor = [NSColor colorWithCatalogName:
                        value[@"catalog"] colorName:value[@"color"]];
                    if (catalogColor == nil)
                        return NO;
                    [orderedRecords addObject:@{ @"key": key,
                        @"color": catalogColor }];
                    continue;
                } else if ([value[@"red"] isKindOfClass:[NSNumber class]] &&
                         [value[@"green"] isKindOfClass:[NSNumber class]] &&
                         [value[@"blue"] isKindOfClass:[NSNumber class]]) {
                    [orderedRecords addObject:@{
                        @"key": key, @"red": value[@"red"],
                        @"green": value[@"green"], @"blue": value[@"blue"],
                        @"alpha": [value[@"alpha"] isKindOfClass:[NSNumber class]]
                            ? value[@"alpha"] : @1
                    }];
                    continue;
                }
            } else if ([value isKindOfClass:[NSString class]]) {
                NSString *localizedValue =
                    [self _localizedKeyFromBundleStringFileForKey:value];
                if (![localizedValue isEqualToString:value]) {
                    NSScanner *localizedScanner =
                        [NSScanner scannerWithString:localizedValue];
                    unsigned int localizedPacked = 0;
                    if ([localizedScanner scanHexInt:&localizedPacked] &&
                        localizedScanner.isAtEnd &&
                        (localizedValue.length == 6 ||
                         localizedValue.length == 8)) {
                        double localizedAlpha = 1.0;
                        if (localizedValue.length == 8) {
                            localizedAlpha = (double)(localizedPacked & 0xffU) / 255.0;
                            localizedPacked >>= 8;
                        }
                        [orderedRecords addObject:@{
                            @"key": key,
                            @"red": @((double)((localizedPacked >> 16) & 0xffU) / 255.0),
                            @"green": @((double)((localizedPacked >> 8) & 0xffU) / 255.0),
                            @"blue": @((double)(localizedPacked & 0xffU) / 255.0),
                            @"alpha": @(localizedAlpha)
                        }];
                        continue;
                    }
                }
                NSString *hex = [(NSString *)value
                    stringByTrimmingCharactersInSet:
                        [NSCharacterSet characterSetWithCharactersInString:@"#"]];
                unsigned int packed = 0;
                NSScanner *scanner = [NSScanner scannerWithString:hex];
                if ((hex.length == 6 || hex.length == 8) &&
                    [scanner scanHexInt:&packed] && scanner.isAtEnd) {
                    double alpha = hex.length == 8
                        ? (double)(packed & 0xffU) / 255.0 : 1.0;
                    if (hex.length == 8)
                        packed >>= 8;
                    [orderedRecords addObject:@{
                        @"key": key, @"red": @((double)((packed >> 16) & 0xffU) / 255.0),
                        @"green": @((double)((packed >> 8) & 0xffU) / 255.0),
                        @"blue": @((double)(packed & 0xffU) / 255.0),
                        @"alpha": @(alpha)
                    }];
                    continue;
                }
            }
            if (rgba.count < 3)
                return NO;
            for (id component in rgba) {
                if (![component isKindOfClass:[NSNumber class]] ||
                    !isfinite([component doubleValue]))
                    return NO;
            }
            [orderedRecords addObject:@{ @"key": key, @"red": rgba[0],
                @"green": rgba[1], @"blue": rgba[2],
                @"alpha": rgba.count > 3 ? rgba[3] : @1 }];
        }
        records = orderedRecords;
    }
    if (![records isKindOfClass:[NSArray class]])
        return NO;

    NSMutableArray *keys = [[NSMutableArray alloc] init];
    NSMutableArray *colors = [[NSMutableArray alloc] init];
    for (id record in records) {
        if (![record isKindOfClass:[NSDictionary class]])
            return NO;
        NSDictionary *entry = record;
        id key = entry[@"key"];
        id red = entry[@"red"];
        id green = entry[@"green"];
        id blue = entry[@"blue"];
        id alpha = entry[@"alpha"];
        id archivedColor = entry[@"color"];
        if ([key isKindOfClass:[NSString class]] &&
            [archivedColor isKindOfClass:[NSColor class]] &&
            ![keys containsObject:key]) {
            [keys addObject:[key copy]];
            [colors addObject:archivedColor];
            continue;
        }
        if (![key isKindOfClass:[NSString class]] ||
            ![red isKindOfClass:[NSNumber class]] ||
            ![green isKindOfClass:[NSNumber class]] ||
            ![blue isKindOfClass:[NSNumber class]] ||
            ![alpha isKindOfClass:[NSNumber class]] ||
            [keys containsObject:key])
            return NO;
        double r = [red doubleValue];
        double g = [green doubleValue];
        double b = [blue doubleValue];
        double a = [alpha doubleValue];
        if (!isfinite(r) || !isfinite(g) || !isfinite(b) || !isfinite(a))
            return NO;
        [keys addObject:[key copy]];
        [colors addObject:[NSColor colorWithCalibratedRed:r green:g blue:b alpha:a]];
    }

    _keyArray = keys;
    _colorArray = colors;
    _flags.colorsLoaded = 1;
    _flags.dirty = 0;
    id editable = dictionary[@"editable"];
    if ([editable isKindOfClass:[NSNumber class]])
        _flags.editable = [editable boolValue];
    return YES;
}

+ (void)initialize
{
    if (self != [NSColorList class])
        return;
    PearsColorListsByName = [[NSMutableDictionary alloc] init];
    PearsRegisteredColorLists = [[NSMutableArray alloc] init];
    PearsDeviceColorLists = [[NSMutableDictionary alloc] init];
    PearsCatalogColorLists = [[NSMutableArray alloc] init];
}

+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)colorListNamed:(NSString *)name
{
    if (name.length == 0)
        return nil;
    /*
     * Catalog-backed names must also resolve through colorWithCatalogName:.
     * Loading is idempotent and invalidated by ColorSync catalog changes.
     */
    PearsLoadColorListCatalogs();
    @synchronized([NSColorList class]) {
        return PearsColorListsByName[name];
    }
}

+ (NSArray<NSColorList *> *)availableColorLists
{
    PearsLoadColorListCatalogs();
    @synchronized([NSColorList class]) {
        return [PearsRegisteredColorLists copy] ?: @[];
    }
}

+ (NSColorList *)_colorListNamed:(NSString *)name forDeviceType:(NSString *)type
{
    if (name.length == 0)
        return nil;
    @synchronized([NSColorList class]) {
        NSString *deviceKey = type.length == 0 ? @"" : type;
        NSString *specificKey = [NSString stringWithFormat:@"%@\n%@", name,
            deviceKey];
        NSColorList *specific = PearsDeviceColorLists[specificKey];
        NSColorList *defaultList = PearsDeviceColorLists[
            [name stringByAppendingString:@"\n"]];
        return specific ?: defaultList ?: PearsColorListsByName[name];
    }
}

+ (NSColorList *)_findColorListNamed:(NSString *)name forDeviceType:(NSString *)type
{
    NSColorList *registered = [self _colorListNamed:name forDeviceType:type];
    if (registered != nil || name.length == 0)
        return registered;
    if (![name isEqualToString:name.lastPathComponent] ||
        (type.length > 0 && ![type isEqualToString:type.lastPathComponent]))
        return nil;
    NSFileManager *manager = [NSFileManager defaultManager];
    NSMutableArray<NSString *> *roots = [[NSMutableArray alloc] init];
    for (NSURL *library in [manager URLsForDirectory:NSLibraryDirectory
            inDomains:NSUserDomainMask | NSLocalDomainMask | NSSystemDomainMask]) {
        if (library.path.length > 0)
            [roots addObject:[library.path stringByAppendingPathComponent:@"Colors"]];
    }
    NSMutableArray<NSString *> *candidates = [[NSMutableArray alloc] init];
    for (NSString *root in roots) {
        if (type.length > 0)
            [candidates addObject:[[root stringByAppendingPathComponent:type]
                stringByAppendingPathComponent:[name stringByAppendingPathExtension:@"clr"]]];
        [candidates addObject:[root stringByAppendingPathComponent:
            [name stringByAppendingPathExtension:@"clr"]]];
    }
    for (NSString *path in candidates) {
        if (![manager fileExistsAtPath:path])
            continue;
        NSColorList *list = [[self alloc] initWithName:name fromFile:path];
        if (list != nil) {
            if (type.length > 0)
                [self _setColorList:list forDeviceType:type];
            else {
                PearsRegisterColorList(list);
            }
            return list;
        }
    }
    return nil;
}

+ (void)_setColorList:(NSColorList *)list forDeviceType:(NSString *)type
{
    if (list == nil)
        return;
    @synchronized([NSColorList class]) {
        NSString *deviceKey = [NSString stringWithFormat:@"%@\n%@",
            list.name, type ?: @""];
        PearsDeviceColorLists[deviceKey] = list;
        list->_flags.hasDeviceSpecificLists = type.length > 0;
    }
}

+ (NSColorList *)_newWithName:(NSString *)name fromPath:(NSString *)path
                forDeviceType:(NSString *)type
{
    if (name.length == 0 || path.length == 0)
        return nil;
    NSColorList *list = [[self alloc] initWithName:name fromFile:path];
    if (list != nil && type.length > 0)
        [self _setColorList:list forDeviceType:type];
    return list;
}

- (instancetype)init
{
    return [self initWithName:@"Untitled"];
}

- (instancetype)initWithName:(NSString *)name
{
    self = [super init];
    if (self == nil)
        return nil;
    _name = [(name.length > 0 ? name : @"Untitled") copy];
    _keyArray = [[NSMutableArray alloc] init];
    _colorArray = [[NSMutableArray alloc] init];
    _flags.colorsLoaded = 1;
    _flags.editable = 1;
    @synchronized([NSColorList class]) {
        if (PearsDeviceColorLists != nil)
            PearsDeviceColorLists[[NSString stringWithFormat:@"%@\n", _name]] = self;
    }
    return self;
}

- (instancetype)initWithName:(NSString *)name fromFile:(id)file
{
    self = [self initWithName:name];
    if (self == nil || file == nil)
        return self;

    NSURL *url = nil;
    if ([file isKindOfClass:[NSURL class]])
        url = file;
    else if ([file isKindOfClass:[NSString class]])
        url = [NSURL fileURLWithPath:file];
    if (url == nil || !url.isFileURL)
        return nil;

    NSError *error = nil;
    NSDictionary *attributes = [NSFileManager.defaultManager
        attributesOfItemAtPath:url.path error:&error];
    NSNumber *fileSize = attributes[NSFileSize];
    if (fileSize != nil && fileSize.unsignedLongLongValue > 32ULL * 1024ULL * 1024ULL)
        return nil;
    NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (data == nil)
        return nil;
    _fileName = [url.path copy];
    id propertyList = [NSPropertyListSerialization propertyListWithData:data
        options:NSPropertyListImmutable format:&format error:&error];
    if (![self pearsInstallPropertyList:propertyList]) {
        NSError *archiveError = nil;
        NSColorList *archiveList =
            [NSKeyedUnarchiver unarchivedObjectOfClass:[NSColorList class]
                fromData:data error:&archiveError];
        if ([archiveList isKindOfClass:[NSColorList class]]) {
            NSMutableArray *decodedKeys = [[NSMutableArray alloc] init];
            NSMutableArray *decodedColors = [[NSMutableArray alloc] init];
            for (NSString *key in archiveList.allKeys) {
                NSColor *color = [archiveList colorWithKey:key];
                if (color == nil)
                    continue;
                [decodedKeys addObject:[key copy]];
                [decodedColors addObject:color];
            }
            _keyArray = decodedKeys;
            _colorArray = decodedColors;
            _flags.colorsLoaded = 1;
            _flags.editable = archiveList.isEditable;
            _flags.dirty = 0;
        } else {
            NSString *contents = [[NSString alloc] initWithData:data
                encoding:NSUTF8StringEncoding];
            NSArray *keys = nil;
            NSArray *colors = nil;
            if (!PearsColorListParseReleaseTwo(contents, &keys, &colors))
                if (!PearsColorListParseCatalog(contents, &keys, &colors))
                    return nil;
            _keyArray = [keys mutableCopy];
            _colorArray = [colors mutableCopy];
            _flags.colorsLoaded = 1;
            _flags.dirty = 0;
        }
    }
    return self;
}

- (NSString *)name { return _name; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p; name = %@; colors = %llu; editable = %@>",
        NSStringFromClass([self class]), self, _name ?: @"",
        [self _count], _flags.editable ? @"YES" : @"NO"];
}

- (NSArray<NSString *> *)allKeys
{
    @synchronized(self) {
        return [_keyArray copy] ?: @[];
    }
}
- (signed char)isEditable { return _flags.editable ? 1 : 0; }

- (unsigned long long)_indexOfKey:(NSString *)key
{
    if (![key isKindOfClass:[NSString class]])
        return (unsigned long long)NSNotFound;
    @synchronized(self) {
        NSUInteger index = [_keyArray indexOfObject:key];
        return index == NSNotFound ? (unsigned long long)NSNotFound :
            (unsigned long long)index;
    }
}

- (signed char)_isUpdated { return _flags.dirty ? 1 : 0; }

- (signed char)_rename:(NSString *)name as:(NSString *)newName
{
    if (![name isKindOfClass:[NSString class]] ||
        ![newName isKindOfClass:[NSString class]] ||
        name.length == 0 || newName.length == 0 ||
        ![_name isEqualToString:name])
        return 0;

    if (!_flags.editable)
        [NSException raise:@"NSColorListNotEditableException"
                    format:@"Cannot modify a non-editable color list."];

    @synchronized([NSColorList class]) {
        NSColorList *conflict = PearsColorListsByName[newName];
        if (conflict != nil && conflict != self)
            return 0;

        if (PearsColorListsByName[_name] == self) {
            [PearsColorListsByName removeObjectForKey:_name];
            PearsColorListsByName[newName] = self;
        }
        _name = [newName copy];
        NSString *oldPrefix = [name stringByAppendingString:@"\n"];
        NSString *newPrefix = [newName stringByAppendingString:@"\n"];
        for (NSString *deviceKey in [PearsDeviceColorLists.allKeys copy]) {
            if (![deviceKey hasPrefix:oldPrefix] ||
                PearsDeviceColorLists[deviceKey] != self)
                continue;
            NSString *suffix = [deviceKey substringFromIndex:oldPrefix.length];
            NSString *replacement = [newPrefix stringByAppendingString:suffix];
            PearsDeviceColorLists[replacement] = self;
            [PearsDeviceColorLists removeObjectForKey:deviceKey];
        }
    }
    _flags.dirty = 1;
    [self pearsDidChange];
    return 1;
}

- (unsigned long long)_count
{
    @synchronized(self) {
        return (unsigned long long)_keyArray.count;
    }
}

- (NSString *)_nameAtIndex:(unsigned long long)index
{
    @synchronized(self) {
        if (index >= (unsigned long long)_keyArray.count)
            return nil;
        id key = _keyArray[(NSUInteger)index];
        return [key isKindOfClass:[NSString class]] ? key : nil;
    }
}

- (NSColor *)_colorAtIndex:(unsigned long long)index
{
    @synchronized(self) {
        if (index >= (unsigned long long)_keyArray.count ||
            index >= (unsigned long long)_colorArray.count)
            return nil;
        id color = _colorArray[(NSUInteger)index];
        return [color isKindOfClass:[NSColor class]] ? color : nil;
    }
}

- (NSColor *)colorWithKey:(NSString *)key
{
    if (key == nil)
        return nil;
    @synchronized(self) {
        NSUInteger index = [_keyArray indexOfObject:key];
        if (index == NSNotFound || index >= _colorArray.count)
            return nil;
        id color = _colorArray[index];
        return [color isKindOfClass:[NSColor class]] ? color : nil;
    }
}

- (void)setColor:(NSColor *)color forKey:(NSString *)key
{
    if (color == nil || ![color isKindOfClass:[NSColor class]] ||
        ![key isKindOfClass:[NSString class]] || key.length == 0 ||
        !_flags.editable)
        return;
    NSUInteger index;
    @synchronized(self) {
        index = [_keyArray indexOfObject:key];
        if (index != NSNotFound) {
            _colorArray[index] = color;
            _flags.dirty = 1;
        }
    }
    if (index == NSNotFound) {
        [self insertColor:color key:key atIndex:_keyArray.count];
        return;
    }
    [self pearsDidChange];
}

- (void)insertColor:(NSColor *)color key:(NSString *)key
             atIndex:(unsigned long long)index
{
    if (!_flags.editable)
        [NSException raise:@"NSColorListNotEditableException"
                    format:@"Cannot modify a non-editable color list."];
    if (color == nil || ![color isKindOfClass:[NSColor class]] ||
        ![key isKindOfClass:[NSString class]] || key.length == 0)
        return;

    @synchronized(self) {
        NSUInteger oldIndex = [_keyArray indexOfObject:key];
        if (oldIndex != NSNotFound) {
            [_keyArray removeObjectAtIndex:oldIndex];
            [_colorArray removeObjectAtIndex:oldIndex];
            if ((unsigned long long)oldIndex < index)
                index--;
        }
        NSUInteger insertionIndex = (NSUInteger)MIN(index, _keyArray.count);
        [_keyArray insertObject:[key copy] atIndex:insertionIndex];
        [_colorArray insertObject:color atIndex:insertionIndex];
        _flags.dirty = 1;
    }
    [self pearsDidChange];
}

- (void)removeColorWithKey:(NSString *)key
{
    if (![key isKindOfClass:[NSString class]] || !_flags.editable)
        return;
    @synchronized(self) {
        NSUInteger index = [_keyArray indexOfObject:key];
        if (index == NSNotFound)
            return;
        [_keyArray removeObjectAtIndex:index];
        if (index < _colorArray.count)
            [_colorArray removeObjectAtIndex:index];
        _flags.dirty = 1;
    }
    [self pearsDidChange];
}

- (signed char)writeToURL:(NSURL *)url error:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    BOOL writesToUserColorDirectory = url == nil;
    NSFileManager *fileManager = [NSFileManager defaultManager];
    if (writesToUserColorDirectory) {
        NSArray<NSURL *> *libraryURLs =
            [fileManager URLsForDirectory:NSLibraryDirectory
                inDomains:NSUserDomainMask];
        NSURL *libraryURL = libraryURLs.firstObject;
        if (libraryURL == nil) {
            PearsColorListSetError(error, 1,
                @"Could not resolve the user Library directory.");
            return 0;
        }
        NSURL *colorsURL = [libraryURL URLByAppendingPathComponent:@"Colors"
            isDirectory:YES];
        NSError *directoryError = nil;
        if (![fileManager createDirectoryAtURL:colorsURL
            withIntermediateDirectories:YES attributes:@{} error:&directoryError]) {
            if (error != NULL)
                *error = directoryError;
            return 0;
        }
        NSString *fileName = [_name stringByAppendingString:@".clr"];
        url = [colorsURL URLByAppendingPathComponent:fileName isDirectory:NO];
    }
    if (url != nil) {
        if (url.isFileURL == NO) {
            PearsColorListSetError(error, 1, @"NSColorList requires a file URL.");
            return 0;
        }
        BOOL isDirectory = NO;
        if ([fileManager fileExistsAtPath:url.path isDirectory:&isDirectory] &&
            isDirectory) {
            NSString *fileName = [_name stringByAppendingString:@".clr"];
            url = [url URLByAppendingPathComponent:fileName isDirectory:NO];
        }
    }
    if (url == nil || !url.isFileURL) {
        PearsColorListSetError(error, 1, @"NSColorList requires a file URL.");
        return 0;
    }
    NSError *serializationError = nil;
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:self
        requiringSecureCoding:YES error:&serializationError];
    if (data == nil) {
        if (error != NULL)
            *error = serializationError;
        return 0;
    }
    NSError *writeError = nil;
    if (![data writeToURL:url options:NSDataWritingAtomic error:&writeError]) {
        if (error != NULL)
            *error = writeError;
        return 0;
    }
    _fileName = [url.path copy];
    _flags.dirty = 0;
    if (writesToUserColorDirectory)
        PearsRegisterColorList(self);
    return 1;
}

- (signed char)writeToFile:(NSString *)file
{
    if (file == nil)
        return [self writeToURL:nil error:NULL];
    if (file.length == 0)
        return 0;
    return [self writeToURL:[NSURL fileURLWithPath:file] error:NULL];
}

- (void)removeFile
{
    if (_fileName.length == 0)
        return;
    NSError *error = nil;
    if ([[NSFileManager defaultManager] removeItemAtPath:_fileName error:&error]) {
        _fileName = nil;
        @synchronized([NSColorList class]) {
            for (NSString *deviceKey in [PearsDeviceColorLists.allKeys copy]) {
                if (PearsDeviceColorLists[deviceKey] == self)
                    [PearsDeviceColorLists removeObjectForKey:deviceKey];
            }
            if (PearsColorListsByName[_name] == self) {
                [PearsColorListsByName removeObjectForKey:_name];
                [PearsRegisteredColorLists removeObjectIdenticalTo:self];
            }
        }
    }
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_name forKey:@"name"];
    [coder encodeObject:PearsColorListEncodedColors(self) forKey:@"colors"];
    [coder encodeBool:_flags.editable forKey:@"editable"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSString *name = [coder decodeObjectOfClass:[NSString class] forKey:@"name"];
    NSSet *allowedClasses = [NSSet setWithObjects:[NSArray class],
        [NSDictionary class], [NSString class], [NSNumber class],
        [NSColor class], [NSColorSpace class], [NSImage class], nil];
    NSArray *records = [coder decodeObjectOfClasses:allowedClasses forKey:@"colors"];
    NSNumber *editable = [coder decodeObjectOfClass:[NSNumber class] forKey:@"editable"];
    self = [self initWithName:name];
    if (self == nil)
        return nil;
    if (records == nil || ![self pearsInstallPropertyList:
            @{ @"colors": records, @"editable": editable ?: @(YES) }])
        return nil;
    return self;
}

@end
