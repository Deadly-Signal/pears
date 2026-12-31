// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenTextView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsTokenTextViewStateKey;
static char PearsTokenTextViewWindowKey;
static char PearsTokenTextViewSeparatorsKey;

@implementation NSTokenTextView

+ (instancetype)tokenTextViewForWindow:(id)window
{
    if (!window) return nil;
    NSTokenTextView *view = objc_getAssociatedObject(window, &PearsTokenTextViewWindowKey);
    if (!view) {
        view = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
        if (view)
            objc_setAssociatedObject(window, &PearsTokenTextViewWindowKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return view;
}
+ (instancetype)trackingTokenTextView:(BOOL)tracking
{
    static NSTokenTextView *trackingView;
    static NSTokenTextView *ordinaryView;
    @synchronized (self) {
        if (tracking) {
            if (!trackingView) trackingView = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
            return trackingView;
        }
        if (!ordinaryView) ordinaryView = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
        return ordinaryView;
    }
}
- (NSCharacterSet *)tokenizingCharacterSet
{
    NSCharacterSet *set = objc_getAssociatedObject(self, &PearsTokenTextViewSeparatorsKey);
    if (set == nil)
        set = objc_getAssociatedObject(self, &PearsTokenTextViewStateKey);
    return set ?: [NSCharacterSet characterSetWithCharactersInString:@",;"];
}
- (void)setTokenizingCharacterSet:(NSCharacterSet *)set
{
    objc_setAssociatedObject(self, &PearsTokenTextViewSeparatorsKey,
        [set copy] ?: [NSCharacterSet characterSetWithCharactersInString:@",;"],
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSRange)rangeForUserCompletion
{
    NSString *string = self.string ?: @"";
    NSUInteger cursor = MIN(NSMaxRange(self.selectedRange), string.length);
    NSUInteger start = cursor;
    NSCharacterSet *set = [self tokenizingCharacterSet];
    while (start > 0 && ![set characterIsMember:[string characterAtIndex:start - 1]])
        start--;
    return NSMakeRange(start, cursor - start);
}
- (void)insertText:(id)value replacementRange:(NSRange)range
{
    if (![value isKindOfClass:[NSString class]])
        return;
    NSString *current = self.string ?: @"";
    if (range.location > current.length || range.length > current.length - range.location)
        return;
    NSString *incoming = value;
    NSCharacterSet *separators = self.tokenizingCharacterSet;
    NSMutableString *normalized = [NSMutableString stringWithCapacity:incoming.length];
    BOOL inWhitespace = NO;
    for (NSUInteger i = 0; i < incoming.length; i++) {
        unichar character = [incoming characterAtIndex:i];
        if ([separators characterIsMember:character]) {
            while (normalized.length > 0 &&
                   [[NSCharacterSet whitespaceAndNewlineCharacterSet]
                       characterIsMember:[normalized characterAtIndex:normalized.length - 1]])
                [normalized deleteCharactersInRange:NSMakeRange(normalized.length - 1, 1)];
            [normalized appendFormat:@"%C ", character];
            inWhitespace = YES;
        } else {
            if (inWhitespace && ![[NSCharacterSet whitespaceAndNewlineCharacterSet]
                                  characterIsMember:character])
                inWhitespace = NO;
            [normalized appendFormat:@"%C", character];
        }
    }
    [self replaceCharactersInRange:range withString:normalized];
}
@end
