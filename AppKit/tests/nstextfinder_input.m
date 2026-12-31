// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFinder.h>
#import <AppKit/NSTextInputContext.h>
#import <AppKit/NSTextCheckingController.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@interface TextFixtureClient : NSObject <NSTextFinderClient, NSTextInputClient,
                                         NSTextCheckingClient>
@property (nonatomic, copy) NSString *string;
@property (nonatomic) NSRange selectedRange;
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string;
- (void)scrollRangeToVisible:(NSRange)range;
- (BOOL)shouldReplaceCharactersInRange:(NSRange)range withString:(NSString *)string;
- (void)setMarkedText:(id)text selectedRange:(NSRange)selection
     replacementRange:(NSRange)replacement;
- (void)insertText:(id)text;
- (void)doCommandBySelector:(SEL)selector;
@end

@implementation TextFixtureClient {
    NSUInteger _commands;
}
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    self.string = [self.string stringByReplacingCharactersInRange:range
                                                       withString:string];
}
- (void)scrollRangeToVisible:(NSRange)range { (void)range; }
- (BOOL)shouldReplaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    (void)range; (void)string; return YES;
}
- (void)setMarkedText:(id)text selectedRange:(NSRange)selection
     replacementRange:(NSRange)replacement
{
    (void)selection;
    NSRange range = replacement.location == NSNotFound
        ? self.selectedRange : replacement;
    [self replaceCharactersInRange:range withString:text];
    self.selectedRange = NSMakeRange(range.location + [text length], 0);
}
- (void)insertText:(id)text
{
    [self replaceCharactersInRange:self.selectedRange withString:text];
}
- (void)doCommandBySelector:(SEL)selector { (void)selector; _commands++; }
@end

@interface TextFixtureEvent : NSObject
@property (nonatomic, copy) NSString *characters;
@property (nonatomic) NSUInteger modifierFlags;
@end
@implementation TextFixtureEvent
@end

int main(void)
{
    TextFixtureClient *client = [[TextFixtureClient alloc] init];
    client.string = @"cat catalog cat";
    NSTextFinder *finder = [[NSTextFinder alloc] init];
    finder.client = client;
    finder.searchString = @"cat";
    if (finder.incrementalMatchRanges.count != 3) return 1;
    finder.matchingType = NSTextFinderMatchingTypeFullWord;
    if (finder.incrementalMatchRanges.count != 2) return 2;
    client.selectedRange = NSMakeRange(0, 0);
    [finder performAction:NSTextFinderActionNextMatch];
    if (!NSEqualRanges(client.selectedRange, NSMakeRange(12, 3))) return 3;
    [finder performAction:NSTextFinderActionPreviousMatch];
    if (!NSEqualRanges(client.selectedRange, NSMakeRange(0, 3))) return 4;
    finder.replacementString = @"fox";
    [finder replaceAll];
    if (![client.string isEqualToString:@"fox catalog fox"]) return 5;

    NSTextInputContext *context = [NSTextInputContext inputContextWithClient:client];
    [context setMarkedText:@"x" selectedRange:NSMakeRange(1, 0)
           replacementRange:NSMakeRange(0, 3)];
    if (!context.hasMarkedText) return 6;
    [context unmarkText];
    TextFixtureEvent *event = [[TextFixtureEvent alloc] init];
    event.characters = @"\r";
    if (![context handleEvent:event]) return 7;
    event.characters = @"z";
    if (![context handleEvent:event] || ![client.string hasSuffix:@"z"]) return 8;

    NSTextCheckingController *checker =
        [[NSTextCheckingController alloc] initWithClient:client];
    NSRange menuRange = NSMakeRange(0, 3);
    id menu = [checker menuAtIndex:0 clickedOnSelection:YES
                    effectiveRange:&menuRange];
    if (menu == nil || ![menu isKindOfClass:[NSMenu class]] ||
        !NSEqualRanges(menuRange, NSMakeRange(0, 3))) return 9;
    [checker invalidate];
    return 0;
}
