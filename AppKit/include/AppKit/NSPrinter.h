// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSGeometry.h>

@interface NSPrinter : NSObject <NSSecureCoding, NSCopying, NSCoding> {
@private
    NSString *_printerName;
    void *_printer;
    NSDictionary *_cachedDeviceDescription;
    int _ppdCreationNum;
    void *_ppdNodes;
    void *_ppdPriv;
}
+ (NSArray *)printerNames;
+ (instancetype)printerWithName:(NSString *)name;
@property (readonly, copy) NSString *name;
@property (readonly, copy) NSString *type;
@property (readonly) NSInteger languageLevel;
@property (readonly, copy) NSDictionary *deviceDescription;
- (instancetype)initWithName:(NSString *)name;
- (NSArray *)paperList;
- (NSSize)pageSizeForPaperName:(NSString *)paperName;
- (NSInteger)status;
@end
