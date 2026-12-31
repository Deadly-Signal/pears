// SPDX-License-Identifier: MIT
#import <AppKit/NSTextCheckingController.h>
#import <AppKit/NSSpellChecker.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTextCheckingStateKey;

static NSMutableDictionary *NSTextCheckingState(id object, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(
        object, &NSTextCheckingStateKey);
    if (state == nil && create) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(object, &NSTextCheckingStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSTextCheckingController

- (instancetype)initWithClient:(id)client
{
    self = [super init];
    if (self != nil) {
        _client = client;
        _spellCheckerDocumentTag = [NSSpellChecker uniqueSpellDocumentTag];
        _spellingFromMenuRange = NSMakeRange(NSNotFound, 0);
        NSTextCheckingState(self, YES)[@"scheduled"] =
            [[NSMutableArray alloc] init];
    }
    return self;
}

- (id)client { return _client; }
- (long long)spellCheckerDocumentTag { return _spellCheckerDocumentTag; }
- (void)setSpellCheckerDocumentTag:(long long)tag
{
    _spellCheckerDocumentTag = tag;
}

- (void)invalidate
{
    if (_spellCheckerDocumentTag != 0) {
        [[NSSpellChecker sharedSpellChecker]
            closeSpellDocumentWithTag:_spellCheckerDocumentTag];
        _spellCheckerDocumentTag = 0;
    }
    _client = nil;
    [NSTextCheckingState(self, NO) removeAllObjects];
}

- (void)dealloc { [self invalidate]; }

- (void)checkTextInRange:(NSRange)range
                   types:(unsigned long long)types
                 options:(NSDictionary *)options
{
    if (_client == nil)
        return;
    SEL selector = sel_registerName("checkTextInRange:types:options:");
    if ([_client respondsToSelector:selector]) {
        ((void (*)(id, SEL, NSRange, unsigned long long, id))objc_msgSend)(
            _client, selector, range, types, options);
        return;
    }
    SEL stringSelector = sel_registerName("string");
    if (![_client respondsToSelector:stringSelector])
        return;
    NSString *string = ((id (*)(id, SEL))objc_msgSend)(_client, stringSelector);
    if (![string isKindOfClass:[NSString class]] ||
        range.location > string.length ||
        range.length > string.length - range.location)
        return;
    if ((types & 1ULL) != 0) {
        NSInteger words = 0;
        NSRange misspelling = [[NSSpellChecker sharedSpellChecker]
            checkSpellingOfString:string startingAt:(NSInteger)range.location
            language:nil wrap:NO
            inSpellDocumentWithTag:_spellCheckerDocumentTag wordCount:&words];
        if (misspelling.location != NSNotFound) {
            SEL resultSelector = sel_registerName(
                "handleTextCheckingResults:forRange:types:options:orthography:wordCount:");
            if ([_client respondsToSelector:resultSelector]) {
                ((void (*)(id, SEL, id, NSRange, unsigned long long, id, id,
                           NSInteger))objc_msgSend)(
                    _client, resultSelector, @[], range, types, options, nil,
                    words);
            }
        }
    }
}

- (void)performPendingTextChecking
{
    NSMutableArray *scheduled = NSTextCheckingState(self, NO)[@"scheduled"];
    for (id entry in [scheduled copy]) {
        if ([entry isKindOfClass:[NSArray class]] && [entry count] == 3) {
            NSRange range = NSMakeRange([entry[0] unsignedLongLongValue],
                                        [entry[1] unsignedLongLongValue]);
            [self checkTextInRange:range types:[entry[2] unsignedLongLongValue]
                           options:nil];
        }
    }
    [scheduled removeAllObjects];
}

- (void)_scheduleTextCheckingForRange:(NSRange)range
{
    NSMutableArray *scheduled = NSTextCheckingState(self, YES)[@"scheduled"];
    [scheduled addObject:@[@(range.location), @(range.length), @1]];
}

- (void)_markForTextCheckingAfterChange
{
    SEL selector = sel_registerName("selectedRange");
    NSRange range = [_client respondsToSelector:selector]
        ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, selector)
        : NSMakeRange(0, 0);
    [self _scheduleTextCheckingForRange:range];
}

- (void)removeAnnotation:(id)annotation
{
    if ([_client respondsToSelector:sel_registerName("removeAnnotation:")])
        ((void (*)(id, SEL, id))objc_msgSend)(
            _client, sel_registerName("removeAnnotation:"), annotation);
}

- (void)removeAnnotation:(id)annotation
                   range:(NSRange)range
                  offset:(unsigned long long)offset
{
    SEL selector = sel_registerName("removeAnnotation:range:offset:");
    if ([_client respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSRange, unsigned long long))objc_msgSend)(
            _client, selector, annotation, range, offset);
    else
        [self removeAnnotation:annotation];
}

- (void)changeSpelling:(id)sender
{
    NSString *word = [sender respondsToSelector:@selector(stringValue)]
        ? ((id (*)(id, SEL))objc_msgSend)(sender, @selector(stringValue)) : nil;
    if (word == nil || _client == nil)
        return;
    SEL selector = sel_registerName("insertText:");
    if ([_client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(_client, selector, word);
}

- (void)ignoreSpelling:(id)sender
{
    (void)sender;
    if (_client == nil || _spellingFromMenuRange.location == NSNotFound ||
        ![_client respondsToSelector:sel_registerName("string")])
        return;
    NSString *string = ((id (*)(id, SEL))objc_msgSend)(
        _client, sel_registerName("string"));
    NSRange range = _spellingFromMenuRange;
    if (![string isKindOfClass:[NSString class]] ||
        range.location > string.length ||
        range.length > string.length - range.location)
        return;
    NSString *word = [string substringWithRange:range];
    [[NSSpellChecker sharedSpellChecker]
        ignoreWord:word inSpellDocumentWithTag:_spellCheckerDocumentTag];
}

- (void)showGuessPanel:(id)sender
{
    (void)sender;
    if ([NSSpellChecker sharedSpellCheckerExists])
        [[NSSpellChecker sharedSpellChecker] guessesForWord:@""];
}

- (id)menuAtIndex:(NSUInteger)index
 clickedOnSelection:(BOOL)selection
     effectiveRange:(NSRange *)range
{
    if (range != NULL)
        *range = NSMakeRange(NSNotFound, 0);
    SEL selector = sel_registerName(
        "textCheckingController:menuAtIndex:clickedOnSelection:effectiveRange:");
    if ([_client respondsToSelector:selector])
        return ((id (*)(id, SEL, id, NSUInteger, BOOL, NSRange *))objc_msgSend)(
            _client, selector, self, index, selection, range);
    // TODO: Construct the standard annotation menu when annotation storage and
    // menu-item presentation are available in this implementation.
    return nil;
}

@end
