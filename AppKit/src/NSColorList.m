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
#import <objc/runtime.h>
#include <math.h>

static NSString * const PearsColorListErrorDomain = @"NSColorListErrorDomain";
static NSMutableDictionary *PearsColorListsByName;
static NSMutableArray *PearsRegisteredColorLists;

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
            @"red": @(color.redComponent),
            @"green": @(color.greenComponent),
            @"blue": @(color.blueComponent),
            @"alpha": @(color.alphaComponent)
        }];
    }
    return records;
}

static NSDictionary *PearsColorListPropertyList(NSColorList *list)
{
    return @{
        @"format": @1,
        @"name": list.name ?: @"Untitled",
        @"editable": @([list isEditable]),
        @"colors": PearsColorListEncodedColors(list)
    };
}

@interface NSColorList ()
- (BOOL)pearsInstallPropertyList:(id)propertyList;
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

@implementation NSColorList

- (BOOL)pearsInstallPropertyList:(id)propertyList
{
    if (![propertyList isKindOfClass:[NSDictionary class]])
        return NO;
    NSDictionary *dictionary = propertyList;
    id records = dictionary[@"colors"];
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
}

+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)colorListNamed:(NSString *)name
{
    if (name.length == 0)
        return nil;
    @synchronized([NSColorList class]) {
        return PearsColorListsByName[name];
    }
}

+ (NSArray<NSColorList *> *)availableColorLists
{
    @synchronized([NSColorList class]) {
        return [PearsRegisteredColorLists copy] ?: @[];
    }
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
    NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (data == nil)
        return nil;
    id propertyList = [NSPropertyListSerialization propertyListWithData:data
        options:NSPropertyListImmutable format:&format error:&error];
    if (![self pearsInstallPropertyList:propertyList])
        return nil;
    _fileName = [url.path copy];
    PearsRegisterColorList(self);
    return self;
}

- (NSString *)name { return _name; }
- (NSArray<NSString *> *)allKeys { return [_keyArray copy] ?: @[]; }
- (signed char)isEditable { return _flags.editable ? 1 : 0; }

- (NSColor *)colorWithKey:(NSString *)key
{
    if (key == nil)
        return nil;
    NSUInteger index = [_keyArray indexOfObject:key];
    if (index == NSNotFound || index >= _colorArray.count)
        return nil;
    id color = _colorArray[index];
    return [color isKindOfClass:[NSColor class]] ? color : nil;
}

- (void)setColor:(NSColor *)color forKey:(NSString *)key
{
    if (color == nil || key.length == 0 || !_flags.editable)
        return;
    NSUInteger index = [_keyArray indexOfObject:key];
    if (index == NSNotFound) {
        [self insertColor:color key:key atIndex:_keyArray.count];
        return;
    }
    _colorArray[index] = color;
    _flags.dirty = 1;
}

- (void)insertColor:(NSColor *)color key:(NSString *)key
             atIndex:(unsigned long long)index
{
    if (color == nil || key.length == 0 || !_flags.editable)
        return;

    NSUInteger oldIndex = [_keyArray indexOfObject:key];
    if (oldIndex != NSNotFound) {
        [_keyArray removeObjectAtIndex:oldIndex];
        [_colorArray removeObjectAtIndex:oldIndex];
        if (oldIndex < index)
            index--;
    }
    NSUInteger insertionIndex = (NSUInteger)MIN(index, _keyArray.count);
    [_keyArray insertObject:[key copy] atIndex:insertionIndex];
    [_colorArray insertObject:color atIndex:insertionIndex];
    _flags.dirty = 1;
}

- (void)removeColorWithKey:(NSString *)key
{
    if (key == nil || !_flags.editable)
        return;
    NSUInteger index = [_keyArray indexOfObject:key];
    if (index == NSNotFound)
        return;
    [_keyArray removeObjectAtIndex:index];
    if (index < _colorArray.count)
        [_colorArray removeObjectAtIndex:index];
    _flags.dirty = 1;
}

- (signed char)writeToURL:(NSURL *)url error:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    if (url == nil || !url.isFileURL) {
        PearsColorListSetError(error, 1, @"NSColorList requires a file URL.");
        return 0;
    }
    NSError *serializationError = nil;
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:
        PearsColorListPropertyList(self) format:NSPropertyListXMLFormat_v1_0
        options:0 error:&serializationError];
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
    PearsRegisterColorList(self);
    return 1;
}

- (signed char)writeToFile:(NSString *)file
{
    if (file.length == 0)
        return 0;
    return [self writeToURL:[NSURL fileURLWithPath:file] error:NULL];
}

- (void)removeFile
{
    if (_fileName.length == 0)
        return;
    NSError *error = nil;
    if ([[NSFileManager defaultManager] removeItemAtPath:_fileName error:&error])
        _fileName = nil;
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
        [NSDictionary class], [NSString class], [NSNumber class], nil];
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
