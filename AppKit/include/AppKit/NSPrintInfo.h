// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSGeometry.h>

@class NSPrinter;

typedef NS_ENUM(NSInteger, NSPrintingOrientation) {
    NSPortraitOrientation = 0,
    NSLandscapeOrientation = 1
};

typedef NS_ENUM(NSUInteger, NSPrintingPaginationMode) {
    NSAutoPagination = 0,
    NSFitPagination = 1,
    NSClipPagination = 2
};

@interface NSPrintInfo : NSObject <NSCopying, NSCoding> {
@private
    NSMutableDictionary *_attributes;
    id _moreVars;
}
+ (instancetype)sharedPrintInfo;
+ (void)setSharedPrintInfo:(NSPrintInfo *)printInfo;
+ (NSSize)sizeForPaperName:(NSString *)name;
+ (NSArray *)allowedAttributeClasses;
+ (NSPrinter *)defaultPrinter;
+ (void)setDefaultPrinter:(NSPrinter *)printer;
- (instancetype)initWithDictionary:(NSDictionary *)dictionary;
- (NSDictionary *)dictionary;
- (void)setDictionary:(NSDictionary *)dictionary;
@property (copy) NSString *paperName;
@property NSSize paperSize;
@property NSPrintingOrientation orientation;
@property double scalingFactor;
@property double leftMargin;
@property double rightMargin;
@property double topMargin;
@property double bottomMargin;
@property (getter=isHorizontallyCentered) BOOL horizontallyCentered;
@property (getter=isVerticallyCentered) BOOL verticallyCentered;
@property NSUInteger horizontalPagination;
@property NSUInteger verticalPagination;
@property (copy) NSString *jobDisposition;
@property (copy) NSPrinter *printer;
@property (readonly) NSRect imageablePageBounds;
@property (readonly, copy) NSString *localizedPaperName;
@property (readonly) NSMutableDictionary *printSettings;
@property (getter=isSelectionOnly) BOOL selectionOnly;
- (NSRect)rectForPage;
- (void)setUpPrintOperationDefaultValues;
- (void)updateFromPMPageFormat;
- (void)updateFromPMPrintSettings;
@end
