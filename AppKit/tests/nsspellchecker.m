// SPDX-License-Identifier: MIT
// Cross-link and exercise safe local NSSpellChecker behavior.
#import <AppKit/NSSpellChecker.h>
#import <AppKit/NSText.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSSpellChecker *checker = [NSSpellChecker sharedSpellChecker];
    if (checker != [NSSpellChecker sharedSpellChecker] ||
        ![NSSpellChecker sharedSpellCheckerExists])
        return 1;
    if (![checker.availableLanguages containsObject:@"en"] ||
        ![checker setLanguage:@"en-US"] ||
        ![checker.language isEqualToString:@"en-US"] ||
        [checker setLanguage:@""])
        return 2;
    if (![checker hasWord:@"hello"] || [checker hasWord:@"123"] ||
        [checker hasLearnedWord:@"pear"])
        return 3;
    [checker learnWord:@"Pear"];
    if (![checker hasLearnedWord:@"pear"])
        return 4;
    [checker forgetWord:@"PEAR"];
    if ([checker hasLearnedWord:@"pear"])
        return 5;
    [checker _setTestCorrectionDictionary:@{ @"teh": @"the" }];
    if (![[checker guessesForWord:@"teh"] containsObject:@"the"])
        return 11;
    if ([checker countWordsInString:@"one 2 two" language:@"en"] != 3)
        return 6;
    NSInteger count = 0;
    NSRange result = [checker checkSpellingOfString:@"one two"
        startingAt:0 language:@"en" wrap:YES inSpellDocumentWithTag:81
        wordCount:&count];
    if (result.location != NSNotFound || count != 2)
        return 7;
    [checker ignoreWord:@"typo" inSpellDocumentWithTag:81];
    if (![[checker ignoredWordsInSpellDocumentWithTag:81]
            containsObject:@"typo"])
        return 8;
    [checker closeSpellDocumentWithTag:81];
    if ([[checker ignoredWordsInSpellDocumentWithTag:81] count] != 0)
        return 9;
    NSText *text = [[NSText alloc] initWithFrame:NSZeroRect];
    text.string = @"plain text";
    text.selectedRange = NSMakeRange(0, 5);
    [text checkSpelling:nil];
    [text ignoreSpelling:nil];
    [text changeSpelling:nil];
    [text showGuessPanel:nil];
    return [checker guessesForWord:@"plain"].count == 0 ? 0 : 10;
}
