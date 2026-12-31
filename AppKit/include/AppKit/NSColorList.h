// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>

@class NSCoder;
@class NSError;
@class NSMutableArray;
@class NSString;

extern NSString * const NSColorListDidChangeNotification;

@interface NSColorList : NSObject <NSSecureCoding> {
@private
    NSMutableArray *_keyArray;
    NSMutableArray *_colorArray;
    struct __CFDictionary *_keyToIndexTable;
    NSString *_name;
    NSString *_printerType;
    NSString *_fileName;
    struct _colorListFlags {
        unsigned int colorsLoaded : 1;
        unsigned int editable : 1;
        unsigned int hasDeviceSpecificLists : 1;
        unsigned int dirty : 1;
        unsigned int hasFrozen : 1;
        unsigned int notificationsDisabled : 1;
        unsigned int hasAttemptedLoadingBundleForDirectory : 1;
        unsigned int isProfileBased : 1;
        unsigned int x8 : 24;
        unsigned int x9 : 32;
    } _flags;
    id _clAuxiliaryStorage;
}

+ (BOOL)supportsSecureCoding;
+ (instancetype)colorListNamed:(NSString *)name;
+ (NSArray<NSColorList *> *)availableColorLists;
+ (NSColorList *)_colorListNamed:(NSString *)name forDeviceType:(NSString *)type;
+ (NSColorList *)_findColorListNamed:(NSString *)name forDeviceType:(NSString *)type;
+ (void)_setColorList:(NSColorList *)list forDeviceType:(NSString *)type;
+ (NSColorList *)_newWithName:(NSString *)name fromPath:(NSString *)path
                forDeviceType:(NSString *)type;

- (instancetype)init;
- (instancetype)initWithName:(NSString *)name;
- (instancetype)initWithName:(NSString *)name fromFile:(id)file;
- (NSString *)name;
- (signed char)_rename:(NSString *)name as:(NSString *)newName;
- (NSArray<NSString *> *)allKeys;
- (signed char)isEditable;
- (unsigned long long)_indexOfKey:(NSString *)key;
- (signed char)_isUpdated;
- (unsigned long long)_count;
- (NSString *)_nameAtIndex:(unsigned long long)index;
- (NSColor *)_colorAtIndex:(unsigned long long)index;
- (NSColor *)colorWithKey:(NSString *)key;
- (void)setColor:(NSColor *)color forKey:(NSString *)key;
- (void)insertColor:(NSColor *)color key:(NSString *)key atIndex:(unsigned long long)index;
- (void)removeColorWithKey:(NSString *)key;
- (void)removeFile;
- (signed char)writeToURL:(NSURL *)url error:(NSError **)error;
- (signed char)writeToFile:(NSString *)file;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
@end
