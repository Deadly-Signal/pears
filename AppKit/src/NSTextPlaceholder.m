// SPDX-License-Identifier: MIT
#import <AppKit/NSTextPlaceholder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSAttributedString.h>
#import <objc/runtime.h>

static char NSTextPlaceholderIdentifierKey;

@implementation NSTextPlaceholder
- (instancetype)initWithIdentifier:(NSString *)identifier text:(id)text doCommit:(BOOL)commit
{
    self = [super init];
    if (self) {
        _text = text;
        _committed = commit;
        objc_setAssociatedObject(self, &NSTextPlaceholderIdentifierKey, [identifier copy],
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
        _placeholderRange = NSMakeRange(NSNotFound, 0);
        _rects = [[NSArray alloc] init];
    }
    return self;
}
- (NSString *)identifier { return objc_getAssociatedObject(self, &NSTextPlaceholderIdentifierKey); }
- (id)owner { return _owner; }
- (void)setOwner:(id)value { if (_owner != value) { _owner = value; } }
- (id)attachment { return _attachment; }
- (void)setAttachment:(id)value { if (_attachment != value) { _attachment = value; } }
- (NSRange)placeholderRange { return _placeholderRange; }
- (void)setPlaceholderRange:(NSRange)value { _placeholderRange = value; }
- (NSArray *)rects { return _rects; }
- (void)setRects:(NSArray *)value { if (_rects != value) { _rects = [value copy]; } }
- (NSAttributedString *)attributedStringValue
{
    // TODO: Preserve attributed placeholder attributes supplied by the text system.
    if ([_text isKindOfClass:[NSAttributedString class]]) return _text;
    if ([_text isKindOfClass:[NSString class]]) return [[NSAttributedString alloc] initWithString:_text];
    return [[NSAttributedString alloc] initWithString:@""];
}
- (signed char)committed { return _committed; }
- (void)commit { _committed = YES; }
- (void)setText:(id)value doCommit:(BOOL)commit
{ if (_text != value) { _text = value; } _committed = commit; }
@end
