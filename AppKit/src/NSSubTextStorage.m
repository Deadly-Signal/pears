// SPDX-License-Identifier: MIT
#import <AppKit/NSSubTextStorage.h>
#import <Foundation/NSAttributedString.h>

static BOOL NSSubRangeValid(NSRange range, NSUInteger length)
{
    return range.location <= length && range.length <= length - range.location;
}

@implementation NSSubTextStorage
- (instancetype)initWithTextStorage:(NSTextStorage *)storage range:(NSRange)range
{
    self = [super init];
    NSUInteger length = storage.length;
    if (!self) return nil;
    if (!NSSubRangeValid(range, length)) return nil;
    _parent = storage;
    _range = range;
    return self;
}
- (instancetype)initWithString:(NSString *)string
{
    return [self initWithAttributedString:[[NSAttributedString alloc] initWithString:string ?: @""]];
}
- (instancetype)initWithString:(NSString *)string attributes:(NSDictionary *)attributes
{
    return [self initWithAttributedString:[[NSAttributedString alloc] initWithString:string ?: @"" attributes:attributes]];
}
- (instancetype)initWithAttributedString:(NSAttributedString *)string
{
    NSTextStorage *storage = [[NSTextStorage alloc] initWithAttributedString:string];
    return [self initWithTextStorage:storage range:NSMakeRange(0, storage.length)];
}
- (NSString *)string
{
    if (!_parent || !NSSubRangeValid(_range, _parent.length)) return @"";
    return [[_parent string] substringWithRange:_range];
}
- (NSUInteger)length { return _range.length; }
- (NSDictionary *)attributesAtIndex:(NSUInteger)index effectiveRange:(NSRange *)range
{
    if (!_parent || index >= _range.length) return nil;
    NSRange parentRange = NSMakeRange(0, 0);
    NSDictionary *attributes = [_parent attributesAtIndex:_range.location + index effectiveRange:&parentRange];
    if (range) {
        NSUInteger start = MAX(parentRange.location, _range.location);
        NSUInteger end = MIN(NSMaxRange(parentRange), NSMaxRange(_range));
        *range = NSMakeRange(start - _range.location, end - start);
    }
    return attributes;
}
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    if (!_parent || !NSSubRangeValid(range, _range.length)) return;
    [_parent replaceCharactersInRange:NSMakeRange(_range.location + range.location, range.length) withString:string ?: @""];
    _range.length = _range.length - range.length + string.length;
}
- (void)setAttributes:(NSDictionary *)attributes range:(NSRange)range
{
    if (_parent && NSSubRangeValid(range, _range.length))
        [_parent setAttributes:attributes range:NSMakeRange(_range.location + range.location, range.length)];
}
- (NSRange)range { return _range; }
- (NSTextStorage *)textStorage { return _parent; }
- (void)setTextStorage:(NSTextStorage *)storage
{
    if (storage && NSSubRangeValid(_range, storage.length)) _parent = storage;
    else { _parent = nil; _range = NSMakeRange(0, 0); }
}
- (id)_subtextStorageFromRange:(NSRange)range
{
    if (!NSSubRangeValid(range, _range.length)) return nil;
    return [[NSSubTextStorage alloc] initWithTextStorage:_parent range:NSMakeRange(_range.location + range.location, range.length)];
}
- (BOOL)allowsOriginalFontMetricsOverride { return YES; }
- (void)processEditingForTextStorage:(id)storage edited:(NSUInteger)edited range:(NSRange)range changeInLength:(NSInteger)length invalidatedRange:(NSRange)invalidatedRange
{
    (void)storage; (void)edited; (void)range; (void)length; (void)invalidatedRange;
    // TODO: Translate parent editing notifications into this view's coordinate space.
}
- (void)textStorage:(id)storage edited:(NSUInteger)edited range:(NSRange)range changeInLength:(NSInteger)length invalidatedRange:(NSRange)invalidatedRange
{
    (void)storage; (void)edited; (void)range; (void)length; (void)invalidatedRange;
    // TODO: Forward bounded edit notifications to registered storage observers.
}
@end
