// SPDX-License-Identifier: MIT
#import <AppKit/NSSpellChecker.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSSet.h>
#import <objc/runtime.h>

static NSString * const NSSpellCheckerLanguageKey = @"language";
static NSString * const NSSpellCheckerLearnedKey = @"learned";
static NSString * const NSSpellCheckerIgnoredKey = @"ignored";
static NSString * const NSSpellCheckerTestCorrectionsKey = @"testCorrections";
NSString * const NSSpellCheckerDidChangeNotification =
    @"NSSpellCheckerDidChangeNotification";

@implementation NSSpellChecker

+ (instancetype)sharedSpellChecker
{
    static NSSpellChecker *checker;
    if (checker == nil)
        checker = [[self alloc] init];
    return checker;
}

+ (BOOL)sharedSpellCheckerExists
{
    return YES;
}

+ (long long)uniqueSpellDocumentTag
{
    static long long nextTag = 1;
    return nextTag++;
}

+ (id)correctionIndicatorUnderlineColor
{
    return nil;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        NSMutableDictionary *state = [[NSMutableDictionary alloc] init];
        state[NSSpellCheckerLanguageKey] = @"en";
        state[NSSpellCheckerLearnedKey] = [[NSMutableSet alloc] init];
        state[NSSpellCheckerIgnoredKey] = [[NSMutableDictionary alloc] init];
        _topLevelPanels = state;
    }
    return self;
}

- (NSMutableDictionary *)_state
{
    return (NSMutableDictionary *)_topLevelPanels;
}

- (NSArray *)availableLanguages
{
    return @[@"en", @"en-US", @"en-GB"];
}

- (NSString *)language
{
    return [self _state][NSSpellCheckerLanguageKey] ?: @"en";
}

- (BOOL)setLanguage:(NSString *)language
{
    if (![language isKindOfClass:[NSString class]] || language.length == 0)
        return NO;
    [self _state][NSSpellCheckerLanguageKey] = [language copy];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSSpellCheckerDidChangeNotification object:self];
    return YES;
}

- (BOOL)_validWord:(NSString *)word
{
    if (![word isKindOfClass:[NSString class]] || word.length == 0)
        return NO;
    for (NSUInteger index = 0; index < word.length; index++) {
        unichar character = [word characterAtIndex:index];
        if ((character >= 'A' && character <= 'Z') ||
            (character >= 'a' && character <= 'z') ||
            character >= 0x80)
            return YES;
    }
    return NO;
}

- (BOOL)hasLearnedWord:(NSString *)word
{
    if (![word isKindOfClass:[NSString class]])
        return NO;
    return [[self _state][NSSpellCheckerLearnedKey]
        containsObject:[word lowercaseString]];
}

- (BOOL)hasWord:(NSString *)word
{
    return [self _validWord:word] || [self hasLearnedWord:word];
}

- (void)learnWord:(NSString *)word
{
    [self learnWord:word language:self.language];
}

- (void)learnWord:(NSString *)word language:(NSString *)language
{
    (void)language;
    if ([self _validWord:word])
        [[self _state][NSSpellCheckerLearnedKey] addObject:[word lowercaseString]];
}

- (void)forgetWord:(NSString *)word
{
    [self forgetWord:word language:self.language];
}

- (void)forgetWord:(NSString *)word language:(NSString *)language
{
    (void)language;
    [[self _state][NSSpellCheckerLearnedKey] removeObject:[word lowercaseString]];
}

- (void)unlearnWord:(NSString *)word
{
    [self forgetWord:word];
}

- (NSArray *)guessesForWord:(NSString *)word
{
    if (![word isKindOfClass:[NSString class]])
        return @[];
    id correction = [self _state][NSSpellCheckerTestCorrectionsKey][word];
    if ([correction isKindOfClass:[NSArray class]])
        return correction;
    return [correction isKindOfClass:[NSString class]] ? @[correction] : @[];
}

- (NSArray *)guessesForWordRange:(NSRange)range
                        inString:(NSString *)string
                         language:(NSString *)language
            inSpellDocumentWithTag:(NSInteger)tag
{
    (void)language;
    (void)tag;
    if (![string isKindOfClass:[NSString class]] ||
        range.location > string.length ||
        range.length > string.length - range.location)
        return @[];
    return [self guessesForWord:[string substringWithRange:range]];
}

- (NSInteger)countWordsInString:(NSString *)string language:(NSString *)language
{
    (void)language;
    if (![string isKindOfClass:[NSString class]])
        return 0;
    NSInteger count = 0;
    BOOL inWord = NO;
    for (NSUInteger index = 0; index < string.length; index++) {
        unichar character = [string characterAtIndex:index];
        BOOL isWord = (character >= 'A' && character <= 'Z') ||
            (character >= 'a' && character <= 'z') ||
            (character >= '0' && character <= '9') || character >= 0x80;
        if (isWord && !inWord)
            count++;
        inWord = isWord;
    }
    return count;
}

- (NSInteger)adjustOffsetToNextWordBoundaryInString:(NSString *)string
                                          startingAt:(NSInteger)offset
{
    if (![string isKindOfClass:[NSString class]] || offset < 0 ||
        (NSUInteger)offset >= string.length)
        return string.length;
    NSUInteger index = (NSUInteger)offset;
    while (index < string.length) {
        unichar character = [string characterAtIndex:index];
        if (character == ' ' || character == '\t' || character == '\n' ||
            character == '\r')
            break;
        index++;
    }
    while (index < string.length) {
        unichar character = [string characterAtIndex:index];
        if (character != ' ' && character != '\t' && character != '\n' &&
            character != '\r')
            break;
        index++;
    }
    return (NSInteger)index;
}

- (NSRange)checkSpellingOfString:(NSString *)string startingAt:(NSInteger)offset
{
    return [self checkSpellingOfString:string startingAt:offset
        language:self.language wrap:NO inSpellDocumentWithTag:0 wordCount:NULL];
}

- (NSRange)checkSpellingOfString:(NSString *)string
                      startingAt:(NSInteger)offset
                        language:(NSString *)language
                            wrap:(BOOL)wrap
        inSpellDocumentWithTag:(NSInteger)tag
                       wordCount:(NSInteger *)wordCount
{
    (void)language;
    (void)tag;
    if (wordCount != NULL)
        *wordCount = [self countWordsInString:string language:language];
    if (![string isKindOfClass:[NSString class]] || offset < 0 ||
        (NSUInteger)offset > string.length)
        return NSMakeRange(NSNotFound, 0);
    // TODO: Add a real language dictionary backend; without one, report no
    // misspellings rather than falsely flagging valid user text.
    (void)wrap;
    return NSMakeRange(NSNotFound, 0);
}

- (void)ignoreWord:(NSString *)word inSpellDocumentWithTag:(NSInteger)tag
{
    if (![word isKindOfClass:[NSString class]])
        return;
    NSMutableDictionary *ignored = [self _state][NSSpellCheckerIgnoredKey];
    NSNumber *key = @(tag);
    NSMutableSet *words = ignored[key];
    if (words == nil) {
        words = [[NSMutableSet alloc] init];
        ignored[key] = words;
    }
    [words addObject:word];
}

- (NSArray *)ignoredWordsInSpellDocumentWithTag:(NSInteger)tag
{
    return [([self _state][NSSpellCheckerIgnoredKey][@(tag)] ?: [NSSet set]) allObjects];
}

- (void)setIgnoredWords:(NSArray *)words inSpellDocumentWithTag:(NSInteger)tag
{
    NSMutableDictionary *ignored = [self _state][NSSpellCheckerIgnoredKey];
    if ([words isKindOfClass:[NSArray class]])
        ignored[@(tag)] = [NSMutableSet setWithArray:words];
    else
        [ignored removeObjectForKey:@(tag)];
}

- (void)closeSpellDocumentWithTag:(NSInteger)tag
{
    [[self _state][NSSpellCheckerIgnoredKey] removeObjectForKey:@(tag)];
}

- (void)_setTestCorrectionDictionary:(NSDictionary *)dictionary
{
    if ([dictionary isKindOfClass:[NSDictionary class]])
        [self _state][NSSpellCheckerTestCorrectionsKey] = [dictionary copy];
    else
        [[self _state] removeObjectForKey:NSSpellCheckerTestCorrectionsKey];
}

@end
