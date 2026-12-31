// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>

@class NSImageSymbolConfiguration;
@interface NSCustomResource : NSObject <NSCoding> {
@private
    NSString *className;
    NSString *resourceName;
    NSString *resourceCatalogName;
    NSNumber *imageIsTemplate;
    NSImageSymbolConfiguration *imageSymbolConfiguration;
    double variableValue;
}
@property (copy) NSString *className;
@property (copy) NSString *resourceName;
@property (copy) NSString *resourceCatalogName;
@property (copy) NSNumber *imageIsTemplate;
@property (copy) NSImageSymbolConfiguration *imageSymbolConfiguration;
@property double variableValue;
- (id)loadImageWithName:(NSString *)name;
- (id)loadSoundWithName:(NSString *)name;
- (id)loadCIImageWithName:(NSString *)name;
@end
