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
    if ([value isKindOfClass:[NSString class]] && range.location <= self.string.length &&
        range.length <= self.string.length - range.location)
        [self replaceCharactersInRange:range withString:value];
}
@end
