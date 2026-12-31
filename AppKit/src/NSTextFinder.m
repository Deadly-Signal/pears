// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFinder.h>
#import <AppKit/NSFindIndicator.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTextFinderStateKey;

static NSMutableDictionary *NSTextFinderState(NSTextFinder *finder, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(finder, &NSTextFinderStateKey);
    if (state == nil && create) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(finder, &NSTextFinderStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static id NSTextFinderSendObject(id object, SEL selector)
{
    return object != nil && [object respondsToSelector:selector]
        ? ((id (*)(id, SEL))objc_msgSend)(object, selector) : nil;
}

@implementation NSTextFinder

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _incrementalEnabled = YES;
        NSTextFinderState(self, YES)[@"matches"] = [[NSArray alloc] init];
        NSTextFinderState(self, YES)[@"search"] = @"";
        NSTextFinderState(self, YES)[@"replacement"] = @"";
        NSTextFinderState(self, YES)[@"options"] = @0;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self != nil) {
        NSMutableDictionary *state = NSTextFinderState(self, YES);
        id search = [coder decodeObjectForKey:@"NSTextFinderSearchString"];
        id replacement = [coder decodeObjectForKey:@"NSTextFinderReplacementString"];
        if ([search isKindOfClass:[NSString class]]) state[@"search"] = search;
        if ([replacement isKindOfClass:[NSString class]]) state[@"replacement"] = replacement;
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:self.searchString forKey:@"NSTextFinderSearchString"];
    [coder encodeObject:self.replacementString forKey:@"NSTextFinderReplacementString"];
}

- (id)client { return _client; }
- (void)setClient:(id)client
{
    if (_client != client) {
        _client = client;
        [self noteClientStringWillChange];
    }
}
- (id)findBarContainer { return _container; }
- (void)setFindBarContainer:(id)container
{
    _container = container;
}
- (BOOL)isIncrementalSearchingEnabled { return _incrementalEnabled != 0; }
- (BOOL)incrementalSearchingEnabled { return [self isIncrementalSearchingEnabled]; }
- (void)setIncrementalSearchingEnabled:(BOOL)enabled
{
    _incrementalEnabled = enabled ? 1 : 0;
    if (enabled) [self noteClientStringWillChange];
}
- (BOOL)incrementalSearchingShouldDimContentView { return _shouldDim != 0; }
- (void)setIncrementalSearchingShouldDimContentView:(BOOL)dim
{
    _shouldDim = dim ? 1 : 0;
}
- (BOOL)findIndicatorNeedsUpdate
{
    return [NSTextFinderState(self, YES)[@"dirty"] boolValue];
}
- (void)setFindIndicatorNeedsUpdate:(BOOL)needsUpdate
{
    NSTextFinderState(self, YES)[@"dirty"] = @(needsUpdate);
}
- (NSArray *)incrementalMatchRanges
{
    return NSTextFinderState(self, YES)[@"matches"];
}
- (NSString *)searchString { return NSTextFinderState(self, YES)[@"search"]; }
- (void)setSearchString:(NSString *)string
{
    NSTextFinderState(self, YES)[@"search"] = [string copy] ?: @"";
    [self noteClientStringWillChange];
}
- (NSString *)replacementString { return NSTextFinderState(self, YES)[@"replacement"]; }
- (void)setReplacementString:(NSString *)string
{
    NSTextFinderState(self, YES)[@"replacement"] = [string copy] ?: @"";
}
- (unsigned long long)searchOptions
{
    return [NSTextFinderState(self, YES)[@"options"] unsignedLongLongValue];
}
- (void)setSearchOptions:(unsigned long long)options
{
    NSTextFinderState(self, YES)[@"options"] = @(options);
    [self noteClientStringWillChange];
}
- (NSTextFinderMatchingType)matchingType
{
    return (NSTextFinderMatchingType)
        [NSTextFinderState(self, YES)[@"matchingType"] unsignedLongLongValue];
}
- (void)setMatchingType:(NSTextFinderMatchingType)type
{
    NSTextFinderState(self, YES)[@"matchingType"] = @((unsigned long long)type);
    [self noteClientStringWillChange];
}
- (NSTextFinderStyle)preferredTextFinderStyle
{
    return (NSTextFinderStyle)_style;
}
- (void)setPreferredTextFinderStyle:(NSTextFinderStyle)style
{
    _style = (unsigned long long)style;
}
- (NSView *)findBarView
{
    id view = NSTextFinderSendObject(_container, sel_registerName("findBarView"));
    return view ?: NSTextFinderState(self, YES)[@"barView"];
}
- (NSView *)findBarViewContainer
{
    return NSTextFinderSendObject(_container, sel_registerName("findBarViewContainer"));
}

- (void)noteClientStringWillChange
{
    NSMutableArray *matches = [[NSMutableArray alloc] init];
    id clientString = NSTextFinderSendObject(_client, sel_registerName("string"));
    NSString *needle = self.searchString;
    if ([clientString isKindOfClass:[NSString class]] && needle.length != 0) {
        unsigned long long searchOptions = self.searchOptions;
        NSStringCompareOptions options = (searchOptions & 1ULL) != 0
            ? NSCaseInsensitiveSearch : 0;
        NSTextFinderMatchingType matchingType = self.matchingType;
        // TODO: Apply regular-expression matching and the client's search-boundary rules.
        NSUInteger cursor = 0;
        while (cursor <= [clientString length]) {
            NSRange range = [clientString rangeOfString:needle options:options
                                                  range:NSMakeRange(cursor, [clientString length] - cursor)];
            if (range.location == NSNotFound) break;
            NSUInteger end = NSMaxRange(range);
            BOOL whole = matchingType == NSTextFinderMatchingTypeFullWord;
            if (matchingType == NSTextFinderMatchingTypeStartsWith &&
                range.location != 0) {
                cursor = end;
                continue;
            }
            BOOL leftBoundary = range.location == 0 ||
                ![[NSCharacterSet alphanumericCharacterSet]
                    characterIsMember:[clientString characterAtIndex:range.location - 1]];
            BOOL rightBoundary = end >= [clientString length] ||
                ![[NSCharacterSet alphanumericCharacterSet]
                    characterIsMember:[clientString characterAtIndex:end]];
            if (!whole || (leftBoundary && rightBoundary))
                [matches addObject:[NSValue valueWithRange:range]];
            cursor = end > cursor ? end : cursor + 1;
        }
    }
    NSTextFinderState(self, YES)[@"matches"] = matches;
    self.findIndicatorNeedsUpdate = YES;
}

- (BOOL)validateAction:(NSTextFinderAction)action
{
    if (action == NSTextFinderActionShowFindInterface) return _container != nil;
    return _client != nil && (action >= NSTextFinderActionNextMatch &&
                             action <= NSTextFinderActionSetSearchString);
}
- (void)performAction:(NSTextFinderAction)action
{
    if (![self validateAction:action]) return;
    if (action == NSTextFinderActionShowFindInterface) {
        NSView *barView = self.findBarView;
        if (barView == nil) {
            barView = [[NSView alloc] initWithFrame:NSZeroRect];
            NSTextFinderState(self, YES)[@"barView"] = barView;
        }
        SEL selector = sel_registerName("setFindBarView:");
        if ([_container respondsToSelector:selector])
            ((void (*)(id, SEL, id))objc_msgSend)(_container, selector, barView);
        return;
    }
    if (action == NSTextFinderActionNextMatch ||
        action == NSTextFinderActionPreviousMatch) {
        NSArray *matches = self.incrementalMatchRanges;
        if (matches.count == 0) return;
        NSUInteger index = 0;
        NSRange selected = _client && [_client respondsToSelector:@selector(selectedRange)]
            ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, @selector(selectedRange))
            : NSMakeRange(NSNotFound, 0);
        for (NSUInteger i = 0; i < matches.count; i++) {
            NSRange candidate = [matches[i] rangeValue];
            if (action == NSTextFinderActionNextMatch && candidate.location > selected.location) {
                index = i; break;
            }
            if (action == NSTextFinderActionPreviousMatch && candidate.location < selected.location)
                index = i;
        }
        NSRange range = [matches[index] rangeValue];
        if ([_client respondsToSelector:@selector(setSelectedRange:)])
            ((void (*)(id, SEL, NSRange))objc_msgSend)(_client, @selector(setSelectedRange:), range);
        if ([_client respondsToSelector:@selector(scrollRangeToVisible:)])
            ((void (*)(id, SEL, NSRange))objc_msgSend)(_client, @selector(scrollRangeToVisible:), range);
        return;
    }
    if (action == NSTextFinderActionReplace) {
        if (![_client respondsToSelector:@selector(replaceCharactersInRange:withString:)])
            return;
        NSRange selected = [_client respondsToSelector:@selector(selectedRange)]
            ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, @selector(selectedRange))
            : NSMakeRange(NSNotFound, 0);
        for (id value in self.incrementalMatchRanges) {
            NSRange range = [value rangeValue];
            if (NSEqualRanges(range, selected)) {
                if (![_client respondsToSelector:
                        @selector(shouldReplaceCharactersInRange:withString:)] ||
                    ((BOOL (*)(id, SEL, NSRange, id))objc_msgSend)(
                        _client, @selector(shouldReplaceCharactersInRange:withString:),
                        range, self.replacementString))
                    ((void (*)(id, SEL, NSRange, id))objc_msgSend)(
                        _client, @selector(replaceCharactersInRange:withString:),
                        range, self.replacementString);
                [self noteClientStringWillChange];
                return;
            }
        }
        return;
    }
    if (action == NSTextFinderActionReplaceAll)
        [self replaceAll];
    // TODO: Implement SetSearchString through the platform find-string pasteboard.
}
- (void)performTextFinderAction:(id)sender
{
    NSInteger action = [sender respondsToSelector:@selector(tag)]
        ? ((NSInteger (*)(id, SEL))objc_msgSend)(sender, @selector(tag)) : 0;
    [self performAction:(NSTextFinderAction)action];
}
- (void)replaceAll
{
    if (_client == nil ||
        ![_client respondsToSelector:@selector(replaceCharactersInRange:withString:)])
        return;
    NSArray *matches = [self.incrementalMatchRanges copy];
    for (id value in [matches reverseObjectEnumerator]) {
        NSRange range = [value rangeValue];
        if (![_client respondsToSelector:@selector(shouldReplaceCharactersInRange:withString:)] ||
            ((BOOL (*)(id, SEL, NSRange, id))objc_msgSend)(
                _client, @selector(shouldReplaceCharactersInRange:withString:),
                range, self.replacementString))
            ((void (*)(id, SEL, NSRange, id))objc_msgSend)(
                _client, @selector(replaceCharactersInRange:withString:),
                range, self.replacementString);
    }
    [self noteClientStringWillChange];
}
- (void)cancelFindIndicator
{
    SEL cancelSelector = sel_registerName("cancelFindIndicator");
    if (_client != nil && [_client respondsToSelector:cancelSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(_client, cancelSelector);
        return;
    }
    // TODO: Track the active indicator by client view and cancel its overlay.
}
+ (void)drawIncrementalMatchHighlightInRect:(NSRect)rect
{
    (void)rect;
    // TODO: Draw the native incremental-match highlight using the current appearance.
}
@end
