// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray;
@class NSPasteboard;
@class NSString;
@protocol NSPasteboardReading <NSObject>
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
+ (unsigned long long)readingOptionsForType:(NSString *)type pasteboard:(NSPasteboard *)pasteboard;
- (id)initWithPasteboardPropertyList:(id)propertyList ofType:(NSString *)type;
@end
@interface NSServicesImportFromDevicePasteboardInfo : NSObject <NSPasteboardReading> {
@private
    id _reserved;
}
@property (readonly) NSString *localizedItemName;
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
+ (unsigned long long)readingOptionsForType:(NSString *)type pasteboard:(NSPasteboard *)pasteboard;
- (id)initWithPasteboardPropertyList:(id)propertyList ofType:(NSString *)type;
@end
