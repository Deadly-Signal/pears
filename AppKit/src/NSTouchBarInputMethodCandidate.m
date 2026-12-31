// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarInputMethodCandidate.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
@implementation NSTouchBarInputMethodCandidate
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithTitle:@""]; }
- (instancetype)initWithTitle:(NSString *)title { return [self initWithTitle:title annotation:nil]; }
- (instancetype)initWithTitle:(NSString *)title annotation:(NSString *)annotation {
    if ((self = [super init])) { _title = [title copy]; _annotation = [annotation copy]; }
    return self;
}
- (unsigned long long)identifier { return _identifier; }
- (void)setIdentifier:(unsigned long long)v { _identifier = v; }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)v { _title = [v copy]; }
- (NSString *)surface { return _surface; }
- (void)setSurface:(NSString *)v { _surface = [v copy]; }
- (NSString *)annotation { return _annotation; }
- (void)setAnnotation:(NSString *)v { _annotation = [v copy]; }
- (signed char)canCacheSize { return 1; }
- (NSString *)stringIdentifier { return [NSString stringWithFormat:@"%llu", _identifier]; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeInt64:(int64_t)_identifier forKey:@"identifier"];
    [coder encodeObject:_title forKey:@"title"]; [coder encodeObject:_surface forKey:@"surface"]; [coder encodeObject:_annotation forKey:@"annotation"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [super init])) { _identifier = (unsigned long long)[coder decodeInt64ForKey:@"identifier"]; _title = [[coder decodeObjectOfClass:[NSString class] forKey:@"title"] copy]; _surface = [[coder decodeObjectOfClass:[NSString class] forKey:@"surface"] copy]; _annotation = [[coder decodeObjectOfClass:[NSString class] forKey:@"annotation"] copy]; }
    return self;
}
@end
