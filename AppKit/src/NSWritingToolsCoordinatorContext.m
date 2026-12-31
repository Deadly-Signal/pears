// SPDX-License-Identifier: MIT
#import <AppKit/NSWritingToolsCoordinatorContext.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUUID.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsWritingContextStringKey;
static char PearsWritingContextIdentifierKey;

@implementation NSWritingToolsCoordinatorContext
- (instancetype)initWithAttributedString:(NSAttributedString *)string range:(NSRange)range
{
    self = [super init];
    if (self != nil) {
        NSUInteger length = string.length;
        NSUInteger location = MIN(range.location, length);
        _range = NSMakeRange(location, MIN(range.length, length - location));
        objc_setAssociatedObject(self, &PearsWritingContextStringKey,
                                 [string copy] ?: [[NSAttributedString alloc] initWithString:@""],
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(self, &PearsWritingContextIdentifierKey,
                                 [NSUUID UUID], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (NSAttributedString *)attributedString
{
    NSAttributedString *string = objc_getAssociatedObject(self, &PearsWritingContextStringKey);
    if (string == nil && [_wtContext respondsToSelector:@selector(attributedString)])
        string = [_wtContext attributedString];
    return string;
}
- (NSRange)range { return _range; }
- (NSUUID *)identifier
{
    id identifier = objc_getAssociatedObject(self, &PearsWritingContextIdentifierKey);
    if (identifier == nil && [_wtContext respondsToSelector:@selector(identifier)])
        identifier = [_wtContext identifier];
    return identifier;
}
- (NSRange)resolvedRange
{
    if ([_wtContext respondsToSelector:@selector(resolvedRange)])
        return ((NSRange (*)(id, SEL))objc_msgSend)(_wtContext, @selector(resolvedRange));
    return _range;
}
- (id)wtContext { return _wtContext; }
- (void)_setWTContext:(id)context { _wtContext = context; }
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p range=%@ identifier=%@>",
            NSStringFromClass([self class]), self, NSStringFromRange(_range), self.identifier];
}
- (void)dealloc { _wtContext = nil; }
@end
