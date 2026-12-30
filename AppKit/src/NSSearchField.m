// SPDX-License-Identifier: MIT
#import <AppKit/NSSearchField.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsSearchFieldStateKey;
static NSMapTable *PearsSearchFieldDelegates;

static NSMapTable *PearsSearchFieldDelegateMap(void)
{
    @synchronized ([NSSearchField class]) {
        if (PearsSearchFieldDelegates == nil)
            PearsSearchFieldDelegates = [NSMapTable weakToWeakObjectsMapTable];
        return PearsSearchFieldDelegates;
    }
}

static NSMutableDictionary *PearsSearchFieldState(NSSearchField *field, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(field, &PearsSearchFieldStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsSearchFieldStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

// Keep the stored list in the same shape as the cell's recent-search list:
// newest-first, nonempty strings, no duplicates, and bounded by maximumRecents.
static NSArray *PearsSearchFieldNormalizedRecents(NSArray *searches,
                                                   NSInteger maximumRecents)
{
    if (maximumRecents <= 0 || searches.count == 0) return @[];

    NSMutableArray *normalized = [NSMutableArray array];
    for (id candidate in searches) {
        if (![candidate isKindOfClass:[NSString class]]) continue;
        NSString *query = [(NSString *)candidate
            stringByTrimmingCharactersInSet:
                [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (query.length == 0 || [normalized containsObject:query]) continue;
        [normalized addObject:query];
        if (normalized.count >= (NSUInteger)maximumRecents) break;
    }
    return [normalized copy];
}

@implementation NSSearchField

- (NSArray *)recentSearches { return PearsSearchFieldState(self, NO)[@"recentSearches"] ?: @[]; }
- (void)setRecentSearches:(NSArray *)searches
{
    NSArray *safeSearches = [searches isKindOfClass:[NSArray class]] ? searches : @[];
    PearsSearchFieldState(self, YES)[@"recentSearches"] =
        PearsSearchFieldNormalizedRecents(safeSearches, self.maximumRecents);
}
- (NSString *)recentsAutosaveName { return PearsSearchFieldState(self, NO)[@"recentsAutosaveName"]; }
- (void)setRecentsAutosaveName:(NSString *)name
{
    NSMutableDictionary *state = PearsSearchFieldState(self, YES);
    if (name == nil) [state removeObjectForKey:@"recentsAutosaveName"];
    else state[@"recentsAutosaveName"] = [name copy];
}
- (id)searchMenuTemplate { return PearsSearchFieldState(self, NO)[@"searchMenuTemplate"]; }
- (void)setSearchMenuTemplate:(id)menu
{
    NSMutableDictionary *state = PearsSearchFieldState(self, YES);
    if (menu == nil) [state removeObjectForKey:@"searchMenuTemplate"];
    else state[@"searchMenuTemplate"] = menu;
}
- (signed char)sendsWholeSearchString
{ return [PearsSearchFieldState(self, NO)[@"sendsWholeSearchString"] boolValue]; }
- (void)setSendsWholeSearchString:(signed char)value
{ PearsSearchFieldState(self, YES)[@"sendsWholeSearchString"] = @(value != 0); }
- (signed char)sendsSearchStringImmediately
{ return [PearsSearchFieldState(self, NO)[@"sendsSearchStringImmediately"] boolValue]; }
- (void)setSendsSearchStringImmediately:(signed char)value
{ PearsSearchFieldState(self, YES)[@"sendsSearchStringImmediately"] = @(value != 0); }
- (NSInteger)maximumRecents
{
    NSNumber *value = PearsSearchFieldState(self, NO)[@"maximumRecents"];
    return value == nil ? 10 : value.integerValue;
}
- (void)setMaximumRecents:(NSInteger)value
{
    NSInteger maximum = MAX(0, value);
    NSMutableDictionary *state = PearsSearchFieldState(self, YES);
    state[@"maximumRecents"] = @(maximum);
    state[@"recentSearches"] =
        PearsSearchFieldNormalizedRecents(self.recentSearches, maximum);
}
- (id<NSSearchFieldDelegate>)delegate
{
    @synchronized ([NSSearchField class]) {
        return [PearsSearchFieldDelegateMap() objectForKey:self];
    }
}
- (void)setDelegate:(id<NSSearchFieldDelegate>)delegate
{
    @synchronized ([NSSearchField class]) {
        NSMapTable *delegates = PearsSearchFieldDelegateMap();
        if (delegate == nil) [delegates removeObjectForKey:self];
        else [delegates setObject:delegate forKey:self];
    }
}

// The compact framework has no cell-backed search-button metrics yet. These
// rectangles keep the inherited control's existing frame and text layout intact.
- (NSRect)searchTextBounds { return self.bounds; }
- (NSRect)searchButtonBounds { return NSZeroRect; }
- (NSRect)cancelButtonBounds { return NSZeroRect; }

- (void)_updateSearchingState
{
    BOOL searching = self.stringValue.length != 0;
    BOOL wasSearching = _sfFlags._isSearching != 0;
    if (wasSearching == searching) return;

    id<NSSearchFieldDelegate> delegate = self.delegate;
    SEL visibilitySelector =
        @selector(searchField:shouldChangeCancelButtonVisibility:);
    BOOL shouldChange = YES;
    if ([delegate respondsToSelector:visibilitySelector])
        shouldChange = [delegate searchField:self
            shouldChangeCancelButtonVisibility:(signed char)searching] != 0;

    if (shouldChange) _sfFlags._isSearching = searching;
    [self setNeedsDisplay:YES];
}

- (void)setStringValue:(NSString *)value
{
    NSString *previousValue = self.stringValue;
    NSString *nextValue = value ?: @"";
    BOOL didChange = ![previousValue isEqualToString:nextValue];
    [super setStringValue:value];
    [self _updateSearchingState];
    if (didChange && self.sendsSearchStringImmediately &&
        self.action != NULL && self.target != nil)
        (void)[self sendAction:self.action to:self.target];
}

- (void)performSearch:(id)sender
{
    (void)sender;
    NSString *query = [self.stringValue stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (query.length == 0) return;
    NSMutableArray *recents = [self.recentSearches mutableCopy];
    [recents removeObject:query];
    if (self.maximumRecents > 0) {
        [recents insertObject:query atIndex:0];
        self.recentSearches = recents;
    } else self.recentSearches = @[];
    (void)[self sendAction:self.action to:self.target];
}

- (void)cancelOperation:(id)sender
{
    (void)sender;
    if (self.stringValue.length == 0) return;
    [self setStringValue:@""];
    if (!self.sendsSearchStringImmediately && self.action != NULL &&
        self.target != nil)
        (void)[self sendAction:self.action to:self.target];
}

@end
