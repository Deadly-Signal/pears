// SPDX-License-Identifier: MIT
#import <AppKit/NSTextCheckingController.h>
#import <AppKit/NSSpellChecker.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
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
- (BOOL)validateClient
{
    return _client != nil && [_client respondsToSelector:sel_registerName("string")];
}
- (BOOL)automaticSpellingCorrectionEnabled
{
    id value = NSTextCheckingState(self, NO)[@"automaticSpellingCorrection"];
    return value == nil ? YES : [value boolValue];
}
- (void)setAutomaticSpellingCorrectionEnabled:(BOOL)enabled
{
    NSTextCheckingState(self, YES)[@"automaticSpellingCorrection"] = @(enabled);
}
- (BOOL)automaticSpellingInProgress
{
    id value = NSTextCheckingState(self, NO)[@"automaticSpellingInProgress"];
    return [value boolValue];
}
- (void)setAutomaticSpellingInProgress:(BOOL)active
{
    NSTextCheckingState(self, YES)[@"automaticSpellingInProgress"] = @(active);
}
- (BOOL)automaticGrammarCheckingEnabled
{
    id value = NSTextCheckingState(self, NO)[@"automaticGrammarChecking"];
    return [value boolValue];
}
- (void)setAutomaticGrammarCheckingEnabled:(BOOL)enabled
{
    NSTextCheckingState(self, YES)[@"automaticGrammarChecking"] = @(enabled);
}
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

- (void)checkTextInSelection
{
    SEL selector = sel_registerName("selectedRange");
    if ([_client respondsToSelector:selector])
        [self checkTextInRange:((NSRange (*)(id, SEL))objc_msgSend)(_client, selector)
                         types:1 options:nil];
}

- (NSArray *)suggestionsForString:(NSString *)string
{
    if (![string isKindOfClass:[NSString class]] || string.length == 0)
        return @[];
    return [[NSSpellChecker sharedSpellChecker] guessesForWord:string] ?: @[];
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
        ? ((id (*)(id, SEL))objc_msgSend)(sender, @selector(stringValue))
        : ([sender respondsToSelector:@selector(title)]
            ? ((id (*)(id, SEL))objc_msgSend)(sender, @selector(title)) : nil);
    if (word == nil || _client == nil)
        return;
    SEL selector = sel_registerName(
        "replaceCharactersInRange:withString:");
    if (_spellingFromMenuRange.location != NSNotFound &&
        [_client respondsToSelector:selector]) {
        ((void (*)(id, SEL, NSRange, id))objc_msgSend)(
            _client, selector, _spellingFromMenuRange, word);
        _spellingFromMenuRange = NSMakeRange(NSNotFound, 0);
        return;
    }
    selector = sel_registerName("insertText:");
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
    NSString *word = nil;
    SEL stringSelector = sel_registerName("string");
    if (_spellingFromMenuRange.location != NSNotFound &&
        [_client respondsToSelector:stringSelector]) {
        NSString *text = ((id (*)(id, SEL))objc_msgSend)(_client, stringSelector);
        if ([text isKindOfClass:[NSString class]] &&
            NSMaxRange(_spellingFromMenuRange) <= text.length)
            word = [text substringWithRange:_spellingFromMenuRange];
    }
    if (word != nil && [NSSpellChecker sharedSpellCheckerExists])
        NSTextCheckingState(self, YES)[@"suggestions"] =
            [self suggestionsForString:word];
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
    NSString *text = [_client respondsToSelector:sel_registerName("string")]
        ? ((id (*)(id, SEL))objc_msgSend)(_client, sel_registerName("string")) : nil;
    NSRange selected = [_client respondsToSelector:sel_registerName("selectedRange")]
        ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, sel_registerName("selectedRange"))
        : NSMakeRange(NSNotFound, 0);
    if (![text isKindOfClass:[NSString class]] || selected.location == NSNotFound ||
        selected.location > text.length || selected.length > text.length - selected.location)
        return nil;
    if (range != NULL) *range = selected;
    _spellingFromMenuRange = selected;
    NSString *word = [text substringWithRange:selected];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    NSArray *guesses = [self suggestionsForString:word];
    NSUInteger suggestionCount = MIN(guesses.count, (NSUInteger)5);
    for (NSUInteger i = 0; i < suggestionCount; i++) {
        NSMenuItem *item = [menu addItemWithTitle:guesses[i]
                                           action:@selector(changeSpelling:)
                                    keyEquivalent:@""];
        item.target = self;
    }
    if (suggestionCount != 0)
        [menu addItem:[NSMenuItem separatorItem]];
    [menu addItemWithTitle:@"Ignore Spelling" action:@selector(ignoreSpelling:)
             keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Show Spelling and Grammar" action:@selector(showGuessPanel:)
             keyEquivalent:@""].target = self;
    return menu;
}

@end
