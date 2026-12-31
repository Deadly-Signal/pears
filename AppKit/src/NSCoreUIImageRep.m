// SPDX-License-Identifier: MIT
#import <AppKit/NSCoreUIImageRep.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <objc/message.h>

@implementation NSCoreUIImageRep
+ (instancetype)imageRepWithCocoaName:(id)name
{
    return [[self alloc] initWithCocoaName:name];
}
- (instancetype)initWithCocoaName:(id)name
{
    if (name == nil)
        return nil;
    self = [super init];
    if (self != nil) {
        _cocoaName = (__bridge struct __CFString *)[name copy];
        NSImage *image = [NSImage imageNamed:name];
        if (image != nil)
            self.size = image.size;
    }
    return self;
}
- (instancetype)initWithCoreUIDrawOptions:(struct __CFDictionary *)options size:(NSSize)size
{
    self = [super init];
    if (self != nil) {
        _coreUIImageOptions = options == NULL ? NULL : (struct __CFDictionary *)CFRetain(options);
        self.size = size;
    }
    return self;
}
- (struct __CFDictionary *)coreUIDrawOptions { return _coreUIImageOptions; }
- (BOOL)isTemplate { return _template != 0; }
- (void)setTemplate:(signed char)value { _template = value != 0; }
- (BOOL)draw
{
    if (_cocoaName == NULL)
        return NO;
    NSImage *image = [NSImage imageNamed:(__bridge NSString *)_cocoaName];
    if (image == nil)
        return NO;
    SEL selector = @selector(drawInRect:);
    if (![image respondsToSelector:selector])
        return NO;
    ((void (*)(id, SEL, NSRect))objc_msgSend)(image, selector,
        NSMakeRect(0.0, 0.0, self.size.width, self.size.height));
    return YES;
}
- (id)copyWithZone:(NSZone *)zone
{
    NSCoreUIImageRep *copy = [[[self class] allocWithZone:zone]
        initWithCoreUIDrawOptions:_coreUIImageOptions size:self.size];
    copy->_template = _template;
    if (_cocoaName != NULL)
        copy->_cocoaName = (struct __CFString *)CFBridgingRetain((__bridge NSString *)_cocoaName);
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_cocoaName == NULL ? nil : (__bridge NSString *)_cocoaName
                 forKey:@"NSCocoaName"];
    [coder encodeObject:_coreUIImageOptions == NULL ? nil :
        (__bridge NSDictionary *)_coreUIImageOptions forKey:@"NSCoreUIDrawOptions"];
    [coder encodeObject:[NSValue valueWithSize:self.size] forKey:@"NSSize"];
    [coder encodeBool:self.isTemplate forKey:@"NSTemplate"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    id name = [coder decodeObjectForKey:@"NSCocoaName"];
    NSDictionary *options = [coder decodeObjectForKey:@"NSCoreUIDrawOptions"];
    self = [self initWithCoreUIDrawOptions:(__bridge struct __CFDictionary *)options
                                      size:[[coder decodeObjectForKey:@"NSSize"] sizeValue]];
    if (self != nil) {
        if (name != nil)
            _cocoaName = (struct __CFString *)CFBridgingRetain(name);
        _template = [coder decodeBoolForKey:@"NSTemplate"];
    }
    return self;
}
- (void)dealloc
{
    if (_coreUIImageOptions != NULL)
        CFRelease(_coreUIImageOptions);
    if (_cocoaName != NULL)
        CFRelease(_cocoaName);
}
@end
