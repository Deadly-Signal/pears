// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSColor.h>
#import <Foundation/NSString.h>

@interface NSCatalogColor : NSColor {
@private
    NSString *catalogNameComponent;
    NSString *colorNameComponent;
    NSColor *genericColor;
}
- (instancetype)initWithCatalogName:(id)name colorName:(id)colorName genericColor:(NSColor *)color;
@property (nonatomic, readonly) NSString *catalogNameComponent;
@property (nonatomic, readonly) NSString *colorNameComponent;
@end

@interface NSDynamicNamedColor : NSCatalogColor
@property (nonatomic, readonly) NSColor *resolvedColor;
@end
