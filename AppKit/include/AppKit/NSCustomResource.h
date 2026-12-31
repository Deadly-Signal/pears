// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>

@class NSImageSymbolConfiguration;
@class NSBundle;
@class NSNumber;
@interface NSCustomResource : NSObject <NSCoding> {
@private
    NSString *className;
    NSString *resourceName;
    NSString *resourceCatalogName;
    NSNumber *imageIsTemplate;
    NSImageSymbolConfiguration *imageSymbolConfiguration;
    double variableValue;
}
+ (NSBundle *)bundleForCurrentNib;
+ (NSBundle *)bundleForImageSearch;
+ (void)pushBundleForImageSearch:(NSBundle *)bundle;
+ (void)popBundleForImageSearch;
@property (copy) NSString *className;
@property (copy) NSString *resourceName;
@property (copy) NSString *resourceCatalogName;
@property (copy) NSNumber *imageIsTemplate;
@property (copy) NSImageSymbolConfiguration *imageSymbolConfiguration;
@property double variableValue;
- (id)loadImageWithName:(NSString *)name;
- (id)loadSoundWithName:(NSString *)name;
- (id)loadCIImageWithName:(NSString *)name;
- (id)awakeAfterUsingCoder:(NSCoder *)coder;
- (id)_loadImageWithName:(NSString *)name
       symbolCatalogName:(NSString *)catalog
     symbolConfiguration:(NSImageSymbolConfiguration *)configuration
         isTemplateValue:(NSNumber *)templateValue
            variableValue:(double)value;
- (id)loadImageWithName:(NSString *)name symbolCatalogName:(NSString *)catalog;
- (id)loadImageWithName:(NSString *)name
       symbolCatalogName:(NSString *)catalog
     symbolConfiguration:(NSImageSymbolConfiguration *)configuration
         isTemplateValue:(NSNumber *)templateValue
            variableValue:(double)value;
@end
