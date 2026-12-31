// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFinder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@interface FinderClient : NSObject <NSTextFinderClient> {
    NSString *_text;
    NSRange _selection;
}
@end

@implementation FinderClient
- (instancetype)init
{
    self = [super init];
    if (self != nil) _text = [@"cat catalog cat" copy];
    return self;
}
- (NSString *)string { return _text; }
- (NSRange)selectedRange { return _selection; }
- (void)setSelectedRange:(NSRange)range { _selection = range; }
- (void)scrollRangeToVisible:(NSRange)range { (void)range; }
- (BOOL)shouldReplaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    (void)range;
    (void)string;
    return YES;
}
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    _text = [[_text stringByReplacingCharactersInRange:range withString:string] copy];
}
@end

int main(void)
{
    FinderClient *client = [[FinderClient alloc] init];
    NSTextFinder *finder = [[NSTextFinder alloc] init];
    finder.client = client;
    finder.searchString = @"cat";
    if (finder.incrementalMatchRanges.count != 3) return 1;
    finder.matchingType = NSTextFinderMatchingTypeFullWord;
    if (finder.incrementalMatchRanges.count != 2) return 2;
    finder.replacementString = @"fox";
    [finder replaceAll];
    if (![client.string isEqualToString:@"fox catalog fox"]) return 3;
    return 0;
}
