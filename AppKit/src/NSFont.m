// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <Foundation/NSString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTFontDescriptor.h>
#import <CoreText/CTFontTraits.h>
#import <CoreText/CTFont.h>
#import <CoreFoundation/CFString.h>
#import <objc/runtime.h>
#import <math.h>

static const void *NSFontCoreTextFontKey = &NSFontCoreTextFontKey;
static NSObject *NSFontFactoryLock;

static CGFloat NSFontSanitizedSize(CGFloat size)
{
    return isfinite(size) && size > 0.0 ? size : 12.0;
}

static CTFontRef NSFontGetCoreTextFont(NSFont *font)
{
    return (__bridge CTFontRef)objc_getAssociatedObject(font, NSFontCoreTextFontKey);
}

static CTFontRef NSFontCreateNamed(NSString *name, CGFloat size)
{
    if (name == nil || [name length] == 0) {
        return NULL;
    }
    CTFontRef font = CTFontCreateWithName((__bridge CFStringRef)name,
                                          NSFontSanitizedSize(size), NULL);
    if (font == NULL) {
        return NULL;
    }
    CFStringRef actualName = CTFontCopyPostScriptName(font);
    BOOL matches = actualName != NULL &&
        [(__bridge NSString *)actualName caseInsensitiveCompare:name] == NSOrderedSame;
    if (actualName != NULL) {
        CFRelease(actualName);
    }
    if (!matches) {
        CFRelease(font);
        return NULL;
    }
    return font;
}

static CTFontRef NSFontCreateSystem(CGFloat size, BOOL bold, BOOL monospaced, CGFloat weight)
{
    CTFontRef base = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,
                                                   NSFontSanitizedSize(size), NULL);
    if (base == NULL) {
        base = CTFontCreateWithName(CFSTR(".AppleSystemUIFont"),
                                    NSFontSanitizedSize(size), NULL);
    }
    if (base == NULL) {
        return NULL;
    }

    if (!bold && !monospaced) {
        return base;
    }

    CTFontDescriptorRef descriptor = CTFontCopyFontDescriptor(base);
    CFRelease(base);
    if (descriptor == NULL) {
        return NULL;
    }

    CTFontSymbolicTraits traits = bold ? kCTFontBoldTrait : 0;
    CGFloat normalizedWeight = fmax(-1.0, fmin(1.0, weight));
    CFNumberRef weightNumber = CFNumberCreate(kCFAllocatorDefault, kCFNumberCGFloatType,
                                               &normalizedWeight);
    const void *keys[] = { kCTFontWeightTrait };
    const void *values[] = { weightNumber };
    CFDictionaryRef traitValues = CFDictionaryCreate(kCFAllocatorDefault, keys, values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFRelease(weightNumber);
    CTFontDescriptorRef weighted = CTFontDescriptorCreateCopyWithAttributes(
        descriptor, traitValues);
    CFRelease(traitValues);
    CTFontDescriptorRef styled = CTFontDescriptorCreateCopyWithSymbolicTraits(
        weighted ?: descriptor, traits, kCTFontBoldTrait);
    if (weighted != NULL) CFRelease(weighted);
    CFRelease(descriptor);
    if (styled == NULL) {
        return NULL;
    }

    CTFontRef result = CTFontCreateWithFontDescriptor(styled, NSFontSanitizedSize(size), NULL);
    CFRelease(styled);
    if (monospaced && result != NULL) {
        CTFontDescriptorRef monoDescriptor = CTFontCopyFontDescriptor(result);
        CFRelease(result);
        result = monoDescriptor == NULL ? NULL :
            CTFontCreateWithName(CFSTR("Menlo-Regular"), NSFontSanitizedSize(size), NULL);
        if (monoDescriptor != NULL) {
            CFRelease(monoDescriptor);
        }
    }
    return result;
}

@implementation NSFont

+ (void)initialize
{
    if (self == [NSFont class]) {
        NSFontFactoryLock = [[NSObject alloc] init];
    }
}

+ (instancetype)fontWithName:(NSString *)fontName size:(CGFloat)fontSize
{
    return [[self alloc] initWithName:fontName size:fontSize];
}

+ (instancetype)fontWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize
{
    return [[self alloc] initWithDescriptor:descriptor size:fontSize];
}

+ (instancetype)systemFontOfSize:(CGFloat)fontSize
{
    @synchronized(NSFontFactoryLock) {
        static NSFont *font;
        static CGFloat cachedSize;
        CGFloat size = NSFontSanitizedSize(fontSize);
        if (font == nil || cachedSize != size) {
            CTFontRef coreTextFont = NSFontCreateSystem(size, NO, NO, 0.0);
            font = coreTextFont == NULL ? nil : [[self alloc] init];
            if (font != nil) {
                objc_setAssociatedObject(font, NSFontCoreTextFontKey,
                                         (__bridge id)coreTextFont,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            if (coreTextFont != NULL) {
                CFRelease(coreTextFont);
            }
            cachedSize = size;
        }
        return font;
    }
}

+ (instancetype)boldSystemFontOfSize:(CGFloat)fontSize
{
    CGFloat size = NSFontSanitizedSize(fontSize);
    CTFontRef coreTextFont = NSFontCreateSystem(size, YES, NO, 0.0);
    if (coreTextFont == NULL) {
        return nil;
    }
    NSFont *font = [[self alloc] init];
    objc_setAssociatedObject(font, NSFontCoreTextFontKey, (__bridge id)coreTextFont,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CFRelease(coreTextFont);
    return font;
}

+ (instancetype)monospacedSystemFontOfSize:(CGFloat)fontSize weight:(CGFloat)weight
{
    CGFloat size = NSFontSanitizedSize(fontSize);
    CTFontRef coreTextFont = NSFontCreateSystem(size, NO, YES, weight);
    if (coreTextFont == NULL) {
        return nil;
    }
    NSFont *font = [[self alloc] init];
    objc_setAssociatedObject(font, NSFontCoreTextFontKey, (__bridge id)coreTextFont,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CFRelease(coreTextFont);
    return font;
}

+ (instancetype)userFontOfSize:(CGFloat)fontSize
{
    return [self systemFontOfSize:fontSize];
}

- (instancetype)initWithName:(NSString *)fontName size:(CGFloat)fontSize
{
    self = [super init];
    if (self != nil) {
        CTFontRef font = NSFontCreateNamed(fontName, fontSize);
        if (font == NULL) {
            return nil;
        }
        objc_setAssociatedObject(self, NSFontCoreTextFontKey, (__bridge id)font,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CFRelease(font);
    }
    return self;
}

- (CGFloat)pointSize
{
    CTFontRef font = (__bridge CTFontRef)objc_getAssociatedObject(self, NSFontCoreTextFontKey);
    return font == NULL ? 0.0 : CTFontGetSize(font);
}

- (instancetype)initWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize
{
    self = [super init];
    if (self == nil || descriptor == nil) return nil;
    CTFontRef font = CTFontCreateWithFontDescriptor((__bridge CTFontDescriptorRef)descriptor,
                                                     NSFontSanitizedSize(fontSize), NULL);
    if (font == NULL) return nil;
    objc_setAssociatedObject(self, NSFontCoreTextFontKey, (__bridge id)font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CFRelease(font);
    return self;
}

- (NSString *)familyName
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    if (font == NULL) return nil;
    CFStringRef value = CTFontCopyFamilyName(font);
    return CFBridgingRelease(value);
}
- (CGFloat)ascender
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetAscent(font);
}
- (CGFloat)descender
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetDescent(font);
}
- (CGFloat)leading
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetLeading(font);
}
- (CGFloat)capHeight
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetCapHeight(font);
}
- (CGFloat)xHeight
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetXHeight(font);
}
- (CGFloat)maximumAdvancement
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetBoundingBox(font).size.width;
}
- (CGFloat)underlinePosition
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetUnderlinePosition(font);
}
- (CGFloat)underlineThickness
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    return font == NULL ? 0.0 : CTFontGetUnderlineThickness(font);
}
- (CGFloat)italicAngle
{
    CTFontRef font = NSFontGetCoreTextFont(self);
    CTFontDescriptorRef descriptor = font == NULL ? NULL : CTFontCopyFontDescriptor(font);
    if (descriptor == NULL) return 0.0;
    CFNumberRef number = (CFNumberRef)CTFontDescriptorCopyAttribute(descriptor,
        kCTFontSlantTrait);
    CGFloat value = 0.0;
    if (number != NULL) {
        CFNumberGetValue(number, kCFNumberCGFloatType, &value);
        CFRelease(number);
    }
    CFRelease(descriptor);
    return value;
}

- (NSString *)fontName
{
    CTFontRef font = (__bridge CTFontRef)objc_getAssociatedObject(self, NSFontCoreTextFontKey);
    if (font == NULL) {
        return nil;
    }
    CFStringRef name = CTFontCopyPostScriptName(font);
    return CFBridgingRelease(name);
}

- (NSFontDescriptor *)fontDescriptor
{
    CTFontRef font = (__bridge CTFontRef)objc_getAssociatedObject(self, NSFontCoreTextFontKey);
    if (font == NULL) {
        return nil;
    }
    CTFontDescriptorRef descriptor = CTFontCopyFontDescriptor(font);
    return CFBridgingRelease(descriptor);
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}

+ (BOOL)supportsSecureCoding
{
    return YES;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:self.fontName forKey:@"NSName"];
    [coder encodeDouble:self.pointSize forKey:@"NSSize"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSString *name = [coder decodeObjectOfClass:[NSString class] forKey:@"NSName"];
    CGFloat size = (CGFloat)[coder decodeDoubleForKey:@"NSSize"];
    return [self initWithName:name size:size];
}

@end
