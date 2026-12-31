// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenTextView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsTokenTextViewStateKey;

@implementation NSTokenTextView

+ (instancetype)tokenTextViewForWindow:(id)window
{
    // TODO: Cache/reuse the token field editor per window like AppKit does.
    (void)window;
    return nil;
}
+ (instancetype)trackingTokenTextView:(BOOL)tracking
{
    // TODO: Connect the tracking editor to the shared token-editor lifecycle.
    (void)tracking;
    return nil;
}
- (NSCharacterSet *)tokenizingCharacterSet
{
    NSCharacterSet *set = objc_getAssociatedObject(self, &PearsTokenTextViewStateKey);
    return set ?: [NSCharacterSet characterSetWithCharactersInString:@",;"];
}
- (NSRange)rangeForUserCompletion
{
    NSString *string = self.string ?: @"";
    NSUInteger cursor = MIN(self.selectedRange.location, string.length);
    NSUInteger start = cursor;
    NSCharacterSet *set = [self tokenizingCharacterSet];
    while (start > 0 && ![set characterIsMember:[string characterAtIndex:start - 1]])
        start--;
    return NSMakeRange(start, cursor - start);
}
- (void)insertText:(id)value replacementRange:(NSRange)range
{
    if ([value isKindOfClass:[NSString class]])
        [self replaceCharactersInRange:range withString:value];
}
@end
