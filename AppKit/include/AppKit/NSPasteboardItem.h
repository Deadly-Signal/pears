// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>

@class NSPasteboard;
@class NSArray;

@interface NSPasteboardItem : NSObject {
@private
    void *_reserved[4];
}
@property (readonly, copy) NSArray *types;
- (id) dataForType:(NSString *)type;
- (BOOL)setDataProvider:(id)provider forTypes:(NSArray *)types;
- (BOOL)setData:(NSData *)data forType:(NSString *)type;
- (BOOL)setString:(NSString *)string forType:(NSString *)type;
- (BOOL)setPropertyList:(id)propertyList forType:(NSString *)type;
- (NSString *)stringForType:(NSString *)type;
- (id)propertyListForType:(NSString *)type;
@end
