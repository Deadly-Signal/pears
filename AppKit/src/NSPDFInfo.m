// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFInfo.h>
#import <AppKit/NSPDFPanel.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSValue.h>
#include <math.h>

@implementation NSPDFInfo
- (instancetype)init {
    self = [super init];
    if (self) { _attributes = [[NSMutableDictionary alloc] init]; _paperSize = NSMakeSize(612.0, 792.0); }
    return self;
}
- (NSURL *)URL { return _URL; }
- (void)setURL:(NSURL *)value { if (_URL != value) { _URL = [value copy]; } }
- (NSArray *)tagNames { return _tagNames; }
- (void)setTagNames:(NSArray *)value { if (_tagNames != value) { _tagNames = [value copy]; } }
- (NSInteger)orientation { return _orientation; }
- (void)setOrientation:(NSInteger)value { _orientation = value; }
- (NSSize)paperSize { return _paperSize; }
- (void)setPaperSize:(NSSize)value { _paperSize = value; }
- (BOOL)isFileExtensionHidden { return _fileExtensionHidden != 0; }
- (void)setFileExtensionHidden:(signed char)value { _fileExtensionHidden = value != 0; }
- (NSMutableDictionary *)attributes { return _attributes; }
- (NSString *)fileExtension { return @"pdf"; }
- (NSPDFPanel *)panel { return [NSPDFPanel panel]; }
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    NSPDFInfo *copy = [[[self class] alloc] init];
    copy.URL = _URL; copy.tagNames = _tagNames; copy.orientation = _orientation;
    copy.paperSize = _paperSize; copy.fileExtensionHidden = _fileExtensionHidden;
    [copy.attributes addEntriesFromDictionary:_attributes];
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:_URL forKey:@"URL"]; [coder encodeObject:_tagNames forKey:@"tagNames"];
    [coder encodeInteger:_orientation forKey:@"orientation"];
    [coder encodeObject:[NSValue valueWithSize:_paperSize] forKey:@"paperSize"];
    [coder encodeObject:_attributes forKey:@"attributes"];
    [coder encodeBool:self.isFileExtensionHidden forKey:@"hidden"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [self init];
    if (self) {
        self.URL = [coder decodeObjectForKey:@"URL"]; self.tagNames = [coder decodeObjectForKey:@"tagNames"];
        _orientation = [coder decodeIntegerForKey:@"orientation"];
        id encodedSize = [coder decodeObjectForKey:@"paperSize"];
        if ([encodedSize respondsToSelector:@selector(sizeValue)]) {
            NSSize size = [encodedSize sizeValue];
            if (size.width > 0.0 && size.height > 0.0 &&
                isfinite(size.width) && isfinite(size.height))
                _paperSize = size;
        }
        NSDictionary *attrs = [coder decodeObjectForKey:@"attributes"];
        if ([attrs isKindOfClass:[NSDictionary class]]) [_attributes addEntriesFromDictionary:attrs];
        _fileExtensionHidden = [coder decodeBoolForKey:@"hidden"];
    }
    return self;
}
@end
