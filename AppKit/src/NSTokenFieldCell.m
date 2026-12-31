// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenFieldCell.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsTokenCellDelegateMapKey;

@implementation NSTokenFieldCell

+ (double)defaultCompletionDelay { return 0.5; }
+ (NSCharacterSet *)defaultTokenizingCharacterSet
{
    return [NSCharacterSet characterSetWithCharactersInString:@",;"];
}
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _tokenizingCharacterSet = [[[self class] defaultTokenizingCharacterSet] copy];
        _completionDelay = [[self class] defaultCompletionDelay];
        _tfcFlags._invalidCache = 1;
    }
    return self;
}
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _tokenizingCharacterSet = [[[self class] defaultTokenizingCharacterSet] copy];
        _completionDelay = [[self class] defaultCompletionDelay];
        _tfcFlags._invalidCache = 1;
    }
    return self;
}
- (id<NSTokenFieldCellDelegate>)delegate
{
    NSMapTable *map = objc_getAssociatedObject([NSTokenFieldCell class],
                                                &PearsTokenCellDelegateMapKey);
    return [map objectForKey:self];
}
- (void)setDelegate:(id<NSTokenFieldCellDelegate>)value
{
    @synchronized ([NSTokenFieldCell class]) {
        NSMapTable *map = objc_getAssociatedObject([NSTokenFieldCell class],
                                                    &PearsTokenCellDelegateMapKey);
        if (map == nil) {
            map = [NSMapTable weakToWeakObjectsMapTable];
            objc_setAssociatedObject([NSTokenFieldCell class], &PearsTokenCellDelegateMapKey,
                                     map, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (value == nil)
            [map removeObjectForKey:self];
        else
            [map setObject:value forKey:self];
    }
}
- (NSUInteger)tokenStyle { return _tfcFlags._style; }
- (void)setTokenStyle:(NSUInteger)value
{
    _tfcFlags._style = (unsigned int)(value & 0xf);
    _tfcFlags._invalidCache = 1;
    [self.controlView setNeedsDisplay:YES];
}
- (double)completionDelay { return _completionDelay; }
- (void)setCompletionDelay:(double)value
{
    _completionDelay = value < 0.0 ? 0.0 : value;
}
- (NSCharacterSet *)tokenizingCharacterSet { return _tokenizingCharacterSet; }
- (void)setTokenizingCharacterSet:(NSCharacterSet *)value
{
    NSCharacterSet *replacement = [value copy] ?: [[self class] defaultTokenizingCharacterSet];
    if (_tokenizingCharacterSet != replacement)
        _tokenizingCharacterSet = replacement;
    _tfcFlags._invalidCache = 1;
}
- (BOOL)allowsEditingTokens { return YES; }
- (BOOL)autoValidationDisabled { return _tfcFlags._validationDisabled; }
- (void)setAutoValidationDisabled:(BOOL)value { _tfcFlags._validationDisabled = value; }

- (NSArray *)_representedObjectsForString:(NSString *)string
                       andAttributedString:(id)attributed
                                     range:(NSRange)range
{
    (void)attributed;
    if (string == nil)
        return @[];
    NSUInteger length = string.length;
    NSUInteger start = MIN(range.location, length);
    NSUInteger end = MIN(NSMaxRange(range), length);
    NSMutableArray *items = [NSMutableArray array];
    NSUInteger segmentStart = start;
    for (NSUInteger index = start; index < end; index++) {
        if ([_tokenizingCharacterSet characterIsMember:[string characterAtIndex:index]]) {
            NSString *piece = [[string substringWithRange:
                NSMakeRange(segmentStart, index - segmentStart)]
                stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (piece.length > 0) {
                id object = piece;
                id<NSTokenFieldCellDelegate> delegate = self.delegate;
                if ([delegate respondsToSelector:@selector(
                    tokenFieldCell:representedObjectForEditingString:)])
                    object = [delegate tokenFieldCell:self
                        representedObjectForEditingString:piece] ?: piece;
                [items addObject:object];
            }
            segmentStart = index + 1;
        }
    }
    NSString *tail = [[string substringWithRange:NSMakeRange(segmentStart, end - segmentStart)]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (tail.length > 0) {
        id object = tail;
        id<NSTokenFieldCellDelegate> delegate = self.delegate;
        if ([delegate respondsToSelector:@selector(
            tokenFieldCell:representedObjectForEditingString:)])
            object = [delegate tokenFieldCell:self
                representedObjectForEditingString:tail] ?: tail;
        [items addObject:object];
    }
    id<NSTokenFieldCellDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(tokenFieldCell:shouldAddObjects:atIndex:)]) {
        NSArray *accepted = [delegate tokenFieldCell:self shouldAddObjects:items
            atIndex:0];
        return [accepted isKindOfClass:[NSArray class]] ? accepted : @[];
    }
    return items;
}
- (void)setObjectValue:(id)value
{
    if ([value isKindOfClass:[NSArray class]]) {
        id<NSTokenFieldCellDelegate> delegate = self.delegate;
        NSArray *objects = value;
        if ([delegate respondsToSelector:@selector(
            tokenFieldCell:shouldAddObjects:atIndex:)]) {
            objects = [delegate tokenFieldCell:self shouldAddObjects:value atIndex:0];
            if (![objects isKindOfClass:[NSArray class]])
                objects = @[];
        }
        _tfcFlags._invalidCache = 0;
        [super setObjectValue:objects];
        return;
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSArray *objects = [self _representedObjectsForString:value
            andAttributedString:nil range:NSMakeRange(0, [value length])];
        [super setObjectValue:objects];
        _tfcFlags._invalidCache = 0;
        return;
    }
    [super setObjectValue:value];
}
- (id)_stringForRepresentedObjects:(NSArray *)objects
{
    NSMutableArray *parts = [NSMutableArray array];
    id<NSTokenFieldCellDelegate> delegate = self.delegate;
    for (id object in objects) {
        id value = [delegate respondsToSelector:@selector(
            tokenFieldCell:displayStringForRepresentedObject:)] ?
            [delegate tokenFieldCell:self displayStringForRepresentedObject:object] :
            [object description];
        [parts addObject:value ?: @""];
    }
    return [parts componentsJoinedByString:@", "];
}
- (NSString *)stringValue
{
    id object = [super objectValue];
    return [object isKindOfClass:[NSArray class]] ?
        [self _stringForRepresentedObjects:object] : [super stringValue];
}
- (id)_attributedStringForRepresentedObjects:(NSArray *)objects
{
    return [self _stringForRepresentedObjects:objects];
}
- (NSRange)rangeForUserCompletion
{
    NSString *string = self.stringValue ?: @"";
    NSUInteger cursor = string.length;
    while (cursor > 0 && ![_tokenizingCharacterSet
        characterIsMember:[string characterAtIndex:cursor - 1]])
        cursor--;
    return NSMakeRange(cursor, string.length - cursor);
}
- (id)textView:(id)view completions:(id)completions
    forPartialWordRange:(NSRange)range indexOfSelectedItem:(NSInteger *)index
{
    (void)view;
    id<NSTokenFieldCellDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(
        tokenFieldCell:completionsForSubstring:indexOfToken:indexOfSelectedItem:)]) {
        NSString *string = self.stringValue ?: @"";
        NSRange safe = NSMakeRange(MIN(range.location, string.length),
            MIN(range.length, string.length - MIN(range.location, string.length)));
        return [delegate tokenFieldCell:self
            completionsForSubstring:[string substringWithRange:safe]
            indexOfToken:0 indexOfSelectedItem:index];
    }
    return completions ?: @[];
}
- (void)textDidChange:(id)notification { (void)notification; _tfcFlags._invalidCache = 1; }
- (void)dealloc { _tokenizingCharacterSet = nil; }
@end
