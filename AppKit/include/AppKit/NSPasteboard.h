// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>

@class NSDictionary;
@class NSMutableDictionary;
@class NSPasteboardItem;

@interface NSPasteboard : NSObject {
@private
    id _pboard;
    int _gen;
    id _owners;
    long long _cachedTypeNameChangeCount;
    id _cachedTypeNames;
    NSMutableDictionary *_promiseTypeNamesByIdentifier;
    id _support;
    id _pasteboardItems;
    void *_reserved[3];
}

+ (instancetype)generalPasteboard;
+ (instancetype)pasteboardWithName:(NSString *)name;

@property (readonly, copy) NSString *name;
@property (readonly) long long changeCount;
@property (readonly, copy) NSArray *types;

- (long long)clearContents;
- (long long)declareTypes:(NSArray *)types owner:(id)owner;
- (long long)addTypes:(NSArray *)types owner:(id)owner;
- (BOOL)setData:(NSData *)data forType:(NSString *)type;
- (BOOL)setString:(NSString *)string forType:(NSString *)type;
- (BOOL)setPropertyList:(id)propertyList forType:(NSString *)type;
- (NSData *)dataForType:(NSString *)type;
- (NSString *)stringForType:(NSString *)type;
- (id)propertyListForType:(NSString *)type;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (BOOL)canReadObjectForClasses:(NSArray *)classes options:(NSDictionary *)options;
- (NSArray *)readObjectsForClasses:(NSArray *)classes options:(NSDictionary *)options;
- (BOOL)writeObjects:(NSArray *)objects;
- (NSArray<NSPasteboardItem *> *)pasteboardItems;
- (void)releaseGlobally;

// The optional NSPasteboardPlatformService bridge is runtime-discovered and
// uses property-list request/reply dictionaries; local storage remains fallback.
@end
