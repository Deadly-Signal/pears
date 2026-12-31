// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSString;
@class NSFontDescriptor;

@interface NSFont : NSObject <NSCopying, NSSecureCoding> {
@private
    void *_font;
}

+ (instancetype)systemFontOfSize:(CGFloat)fontSize;
+ (instancetype)boldSystemFontOfSize:(CGFloat)fontSize;
+ (instancetype)monospacedSystemFontOfSize:(CGFloat)fontSize weight:(CGFloat)weight;
+ (instancetype)userFontOfSize:(CGFloat)fontSize;
+ (instancetype)fontWithName:(NSString *)fontName size:(CGFloat)fontSize;

@property (nonatomic, readonly) CGFloat pointSize;
@property (nonatomic, readonly, copy) NSString *fontName;
@property (nonatomic, readonly) NSFontDescriptor *fontDescriptor;
@property (nonatomic, readonly, copy) NSString *familyName;
@property (nonatomic, readonly) CGFloat ascender;
@property (nonatomic, readonly) CGFloat descender;
@property (nonatomic, readonly) CGFloat leading;
@property (nonatomic, readonly) CGFloat capHeight;
@property (nonatomic, readonly) CGFloat xHeight;
@property (nonatomic, readonly) CGFloat maximumAdvancement;
@property (nonatomic, readonly) CGFloat underlinePosition;
@property (nonatomic, readonly) CGFloat underlineThickness;
@property (nonatomic, readonly) CGFloat italicAngle;

- (instancetype)initWithName:(NSString *)fontName size:(CGFloat)fontSize;
+ (instancetype)fontWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize;
- (instancetype)initWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize;

@end
