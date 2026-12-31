// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSRange.h>

@class NSDictionary;

FOUNDATION_EXPORT NSString * const NSSpellCheckerDidChangeNotification;

@interface NSSpellChecker : NSObject {
@private
    id _topLevelPanels;
    id _guessesBrowser;
    id _wordField;
    id _languagePopUp;
    id _spellingPanel;
    id _correctButton;
    id _guessButton;
    id _ignoreButton;
    id _languagesPanel;
    id _languagesBrowser;
    id _defineButton;
    id _substitutionsPanel;
    id _learnButton;
    id _infoField;
    id _grammarControl;
    unsigned int _scFlags;
}

+ (instancetype)sharedSpellChecker;
+ (BOOL)sharedSpellCheckerExists;
+ (long long)uniqueSpellDocumentTag;
+ (id)correctionIndicatorUnderlineColor;

@property (nonatomic, readonly, copy) NSArray *availableLanguages;
- (NSString *)language;
- (BOOL)setLanguage:(NSString *)language;

- (NSRange)checkSpellingOfString:(NSString *)string startingAt:(NSInteger)offset;
- (NSRange)checkSpellingOfString:(NSString *)string
                      startingAt:(NSInteger)offset
                        language:(NSString *)language
                            wrap:(BOOL)wrap
        inSpellDocumentWithTag:(NSInteger)tag
                       wordCount:(NSInteger *)wordCount;
- (BOOL)hasWord:(NSString *)word;
- (BOOL)hasLearnedWord:(NSString *)word;
- (NSArray *)guessesForWord:(NSString *)word;
- (NSArray *)guessesForWordRange:(NSRange)range
                        inString:(NSString *)string
                         language:(NSString *)language
            inSpellDocumentWithTag:(NSInteger)tag;
- (void)learnWord:(NSString *)word;
- (void)learnWord:(NSString *)word language:(NSString *)language;
- (void)forgetWord:(NSString *)word;
- (void)forgetWord:(NSString *)word language:(NSString *)language;
- (void)unlearnWord:(NSString *)word;
- (NSInteger)countWordsInString:(NSString *)string language:(NSString *)language;
- (NSInteger)adjustOffsetToNextWordBoundaryInString:(NSString *)string
                                          startingAt:(NSInteger)offset;
- (void)ignoreWord:(NSString *)word inSpellDocumentWithTag:(NSInteger)tag;
- (NSArray *)ignoredWordsInSpellDocumentWithTag:(NSInteger)tag;
- (void)setIgnoredWords:(NSArray *)words inSpellDocumentWithTag:(NSInteger)tag;
- (void)closeSpellDocumentWithTag:(NSInteger)tag;
- (void)_setTestCorrectionDictionary:(NSDictionary *)dictionary;
@end
