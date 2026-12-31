// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFinder.h>
#import <AppKit/NSFindIndicator.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSRegularExpression.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTextFinderStateKey;
static char NSTextFinderIndicatorsKey;

static NSMutableDictionary *NSTextFinderIndicators(BOOL create)
{
    NSMutableDictionary *indicators = objc_getAssociatedObject(
        [NSTextFinder class], &NSTextFinderIndicatorsKey);
    if (indicators == nil && create) {
        indicators = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject([NSTextFinder class],
                                 &NSTextFinderIndicatorsKey, indicators,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return indicators;
}

static NSValue *NSTextFinderViewKey(id view)
{
    return [NSValue valueWithPointer:(__bridge const void *)view];
}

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

@interface NSFindIndicator (NSTextFinderCancellation)
- (void)_cancel;
@end

@implementation NSTextFinder

+ (void)_setFindIndicator:(NSFindIndicator *)indicator forView:(NSView *)view
{
    if (view == nil) return;
    NSMutableDictionary *indicators = NSTextFinderIndicators(YES);
    NSValue *key = NSTextFinderViewKey(view);
    if (indicator == nil)
        [indicators removeObjectForKey:key];
    else
        indicators[key] = indicator;
}

+ (NSFindIndicator *)_findIndicatorForView:(NSView *)view
{
    return view != nil ? NSTextFinderIndicators(NO)[NSTextFinderViewKey(view)] : nil;
}

+ (void)_cancelFindIndicatorForView:(NSView *)view
{
    NSFindIndicator *indicator = [self _findIndicatorForView:view];
    [indicator _cancel];
    [self _setFindIndicator:nil forView:view];
}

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
    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:@"Find"];
    [pasteboard declareTypes:@[@"NSStringPboardType"] owner:nil];
    [pasteboard setString:self.searchString forType:@"NSStringPboardType"];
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
        if ((searchOptions & 8ULL) != 0)
            options |= (NSStringCompareOptions)128; // NSDiacriticInsensitiveSearch
        NSTextFinderMatchingType matchingType = self.matchingType;
        // TODO: Honor segmented client search boundaries when the client
        // protocol exposes a boundary enumeration API.
        NSUInteger cursor = 0;
        NSRegularExpression *expression = nil;
        if (matchingType == NSTextFinderMatchingTypeRegularExpression) {
            NSRegularExpressionOptions regexOptions =
                (searchOptions & 1ULL) != 0 ? NSRegularExpressionCaseInsensitive : 0;
            expression = [[NSRegularExpression alloc]
                initWithPattern:needle options:regexOptions error:nil];
            if (expression == nil) {
                NSTextFinderState(self, YES)[@"matches"] = matches;
                self.findIndicatorNeedsUpdate = YES;
                return;
            }
        }
        while (cursor <= [clientString length]) {
            NSRange searchRange = NSMakeRange(
                cursor, [clientString length] - cursor);
            NSRange range = expression != nil
                ? [expression rangeOfFirstMatchInString:clientString
                                                options:0
                                                  range:searchRange]
                : [clientString rangeOfString:needle options:options
                                        range:searchRange];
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
            // Search one UTF-16 code unit later so overlapping matches (for
            // example "ana" in "banana") are retained.
            cursor = range.location + 1;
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
        BOOL forward = action == NSTextFinderActionNextMatch;
        if ((self.searchOptions & 4ULL) != 0) forward = !forward;
        NSUInteger index = action == NSTextFinderActionPreviousMatch
            ? matches.count - 1 : 0;
        if (!forward) index = matches.count - 1;
        NSRange selected = _client && [_client respondsToSelector:@selector(selectedRange)]
            ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, @selector(selectedRange))
            : NSMakeRange(NSNotFound, 0);
        BOOL found = selected.location == NSNotFound;
        for (NSUInteger i = 0; i < matches.count; i++) {
            NSRange candidate = [matches[i] rangeValue];
            if (forward && candidate.location >= NSMaxRange(selected)) {
                index = i; found = YES; break;
            }
            if (!forward && NSMaxRange(candidate) <= selected.location) {
                index = i; found = YES;
            }
        }
        if (!found && (self.searchOptions & 2ULL) == 0) return;
        NSRange range = [matches[index] rangeValue];
        if ([_client respondsToSelector:@selector(setSelectedRange:)])
            ((void (*)(id, SEL, NSRange))objc_msgSend)(_client, @selector(setSelectedRange:), range);
        if ([_client respondsToSelector:@selector(scrollRangeToVisible:)])
            ((void (*)(id, SEL, NSRange))objc_msgSend)(_client, @selector(scrollRangeToVisible:), range);
        SEL delegateSelector = sel_registerName("textFinder:didFind:");
        id delegate = NSTextFinderSendObject(self, sel_registerName("delegate"));
        if ([delegate respondsToSelector:delegateSelector])
            ((void (*)(id, SEL, id, NSRange))objc_msgSend)(
                delegate, delegateSelector, self, range);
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
    if (action == NSTextFinderActionSetSearchString &&
        [_client respondsToSelector:@selector(selectedRange)] &&
        [_client respondsToSelector:sel_registerName("string")]) {
        NSString *string = ((id (*)(id, SEL))objc_msgSend)(
            _client, sel_registerName("string"));
        NSRange range = ((NSRange (*)(id, SEL))objc_msgSend)(
            _client, @selector(selectedRange));
        if ([string isKindOfClass:[NSString class]] &&
            range.location != NSNotFound &&
            range.location <= string.length &&
            range.length <= string.length - range.location)
            self.searchString = [string substringWithRange:range];
    }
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
    NSRange originalSelection = [_client respondsToSelector:@selector(selectedRange)]
        ? ((NSRange (*)(id, SEL))objc_msgSend)(_client, @selector(selectedRange))
        : NSMakeRange(NSNotFound, 0);
    NSInteger selectionDelta = 0;
    NSArray *matches = [self.incrementalMatchRanges copy];
    for (id value in [matches reverseObjectEnumerator]) {
        NSRange range = [value rangeValue];
        if (![_client respondsToSelector:@selector(shouldReplaceCharactersInRange:withString:)] ||
            ((BOOL (*)(id, SEL, NSRange, id))objc_msgSend)(
                _client, @selector(shouldReplaceCharactersInRange:withString:),
                range, self.replacementString)) {
            ((void (*)(id, SEL, NSRange, id))objc_msgSend)(
                _client, @selector(replaceCharactersInRange:withString:),
                range, self.replacementString);
            if (originalSelection.location != NSNotFound &&
                NSMaxRange(range) <= originalSelection.location)
                selectionDelta += (NSInteger)self.replacementString.length -
                                  (NSInteger)range.length;
        }
    }
    [self noteClientStringWillChange];
    if (originalSelection.location != NSNotFound &&
        [_client respondsToSelector:@selector(setSelectedRange:)]) {
        NSString *text = NSTextFinderSendObject(_client, @selector(string));
        NSInteger adjusted = (NSInteger)originalSelection.location + selectionDelta;
        NSUInteger location = (NSUInteger)MAX(0, adjusted);
        location = MIN(location, [text respondsToSelector:@selector(length)]
                                   ? [text length] : location);
        ((void (*)(id, SEL, NSRange))objc_msgSend)(
            _client, @selector(setSelectedRange:),
            NSMakeRange(location, originalSelection.length));
    }
}
- (void)cancelFindIndicator
{
    SEL cancelSelector = sel_registerName("cancelFindIndicator");
    if (_client != nil && [_client respondsToSelector:cancelSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(_client, cancelSelector);
        return;
    }
    id view = NSTextFinderSendObject(_client, sel_registerName("contentView"));
    if (view == nil) {
        NSRange range = NSMakeRange(NSNotFound, 0);
        SEL selector = sel_registerName("contentViewAtIndex:effectiveCharacterRange:");
        if ([_client respondsToSelector:selector])
            view = ((id (*)(id, SEL, NSUInteger, NSRange *))objc_msgSend)(
                _client, selector, 0, &range);
    }
    if (view == nil) return;
    [NSTextFinder _cancelFindIndicatorForView:view];
}
+ (void)drawIncrementalMatchHighlightInRect:(NSRect)rect
{
    [[NSColor selectedControlColor] setFill];
    NSRectFill(rect);
}
@end
