// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSSet;
@class NSArray;

@interface NSUserInterfaceCompressionOptions : NSObject <NSSecureCoding, NSCopying, NSCoding> {
@private
    NSSet *_identifiers;
}
+ (instancetype)standardOptions;
+ (instancetype)breakEqualWidthsOption;
+ (instancetype)hideImagesOption;
+ (instancetype)hideTextOption;
+ (instancetype)hideTitleOption;
+ (instancetype)hideImageOption;
+ (instancetype)hideAXTitleOption;
+ (instancetype)reduceMetricsOption;
- (instancetype)initWithIdentifier:(id)identifier;
- (instancetype)initWithCompressionOptions:(NSUserInterfaceCompressionOptions *)options;
- (instancetype)initWithCompressionOptionsArray:(NSArray *)options;
@property (readonly, getter=isEmpty) BOOL empty;
@property (readonly, copy) NSSet *identifiers;
- (BOOL)containsOptions:(NSUserInterfaceCompressionOptions *)options;
- (BOOL)intersectsOptions:(NSUserInterfaceCompressionOptions *)options;
- (instancetype)optionsByAddingOptions:(NSUserInterfaceCompressionOptions *)options;
- (instancetype)optionsByRemovingOptions:(NSUserInterfaceCompressionOptions *)options;
- (instancetype)compressedOptions;
@end
