// SPDX-License-Identifier: MIT
#import <AppKit/NSSearchField.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSString.h>
#import <Foundation/NSAttributedString.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSEvent.h>
#import <math.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsSearchFieldStateKey;
static char PearsSearchMenuOwnerKey;
static NSMapTable *PearsSearchFieldDelegates;

@interface NSSearchField (PearsSearchFieldMenuActions)
- (void)_selectRecentSearch:(NSMenuItem *)item;
- (void)_selectSearchScope:(NSMenuItem *)item;
@end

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

static NSString *PearsSearchFieldAutosaveKey(NSString *name)
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0) return nil;
    return [@"NSSearchFieldRecentSearches." stringByAppendingString:name];
}

@implementation NSSearchField

- (NSArray *)recentSearches { return PearsSearchFieldState(self, NO)[@"recentSearches"] ?: @[]; }
- (void)setRecentSearches:(NSArray *)searches
{
    NSArray *safeSearches = [searches isKindOfClass:[NSArray class]] ? searches : @[];
    PearsSearchFieldState(self, YES)[@"recentSearches"] =
        PearsSearchFieldNormalizedRecents(safeSearches, self.maximumRecents);
    NSString *key = PearsSearchFieldAutosaveKey(self.recentsAutosaveName);
    if (key != nil)
        [[NSUserDefaults standardUserDefaults] setObject:self.recentSearches forKey:key];
    [self updateCell:self.cell];
}
- (NSString *)recentsAutosaveName { return PearsSearchFieldState(self, NO)[@"recentsAutosaveName"]; }
- (void)setRecentsAutosaveName:(NSString *)name
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0) name = nil;
    NSMutableDictionary *state = PearsSearchFieldState(self, YES);
    NSString *oldName = state[@"recentsAutosaveName"];
    NSString *oldKey = PearsSearchFieldAutosaveKey(oldName);
    if (oldKey != nil)
        [[NSUserDefaults standardUserDefaults] setObject:self.recentSearches forKey:oldKey];
    if (name == nil) [state removeObjectForKey:@"recentsAutosaveName"];
    else state[@"recentsAutosaveName"] = [name copy];
    NSString *key = PearsSearchFieldAutosaveKey(name);
    NSArray *saved = key != nil ?
        [[NSUserDefaults standardUserDefaults] arrayForKey:key] : nil;
    if (saved != nil) {
        state[@"recentSearches"] =
            PearsSearchFieldNormalizedRecents(saved, self.maximumRecents);
    } else if (key != nil) {
        [[NSUserDefaults standardUserDefaults] setObject:self.recentSearches forKey:key];
    }
    [self updateCell:self.cell];
}
- (id)searchMenuTemplate { return PearsSearchFieldState(self, NO)[@"searchMenuTemplate"]; }
- (void)setSearchMenuTemplate:(id)menu
{
    NSMutableDictionary *state = PearsSearchFieldState(self, YES);
    if (menu == nil) [state removeObjectForKey:@"searchMenuTemplate"];
    else state[@"searchMenuTemplate"] = menu;
    [self updateCell:self.cell];
    [self setNeedsDisplay:YES];
}
- (NSArray *)scopeButtonTitles
{
    return PearsSearchFieldState(self, NO)[@"scopeButtonTitles"] ?: @[];
}
- (void)setScopeButtonTitles:(NSArray *)titles
{
    NSArray *safeTitles = [titles isKindOfClass:[NSArray class]] ? [titles copy] : @[];
    PearsSearchFieldState(self, YES)[@"scopeButtonTitles"] = safeTitles;
    if (self.selectedScopeButtonIndex >= (NSInteger)safeTitles.count)
        [self setSelectedScopeButtonIndex:-1];
    [self updateCell:self.cell];
    [self setNeedsDisplay:YES];
}
- (NSInteger)selectedScopeButtonIndex
{
    NSNumber *value = PearsSearchFieldState(self, NO)[@"selectedScopeButtonIndex"];
    return value == nil ? -1 : value.integerValue;
}
- (void)setSelectedScopeButtonIndex:(NSInteger)index
{
    NSInteger count = (NSInteger)self.scopeButtonTitles.count;
    if (index < -1 || index >= count) return;
    NSInteger oldIndex = self.selectedScopeButtonIndex;
    if (oldIndex == index) return;
    PearsSearchFieldState(self, YES)[@"selectedScopeButtonIndex"] = @(index);
    id<NSSearchFieldDelegate> delegate = self.delegate;
    SEL selector = @selector(searchField:didChangeScopeState:);
    if ([delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSInteger))objc_msgSend)(delegate, selector, self, index);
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
    NSString *key = PearsSearchFieldAutosaveKey(self.recentsAutosaveName);
    if (key != nil)
        [[NSUserDefaults standardUserDefaults] setObject:self.recentSearches forKey:key];
    [self updateCell:self.cell];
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

- (NSRect)searchTextBounds
{
    NSRect bounds = self.bounds;
    CGFloat buttonWidth = fmin(22.0, fmax(0.0, bounds.size.height));
    CGFloat inset = fmin(6.0, fmax(0.0, bounds.size.height * 0.25));
    BOOL rtl = self.userInterfaceLayoutDirection == 1;
    CGFloat leadingButtonWidth = buttonWidth;
    CGFloat trailingButtonWidth = _sfFlags._isSearching ? buttonWidth : 0.0;
    bounds.origin.x += (rtl ? trailingButtonWidth : leadingButtonWidth) + inset;
    bounds.size.width -= leadingButtonWidth + trailingButtonWidth + inset * 2.0;
    bounds.origin.y += inset;
    bounds.size.height -= inset * 2.0;
    if (bounds.size.width < 0.0) bounds.size.width = 0.0;
    if (bounds.size.height < 0.0) bounds.size.height = 0.0;
    return bounds;
}
- (NSRect)searchButtonBounds
{
    NSRect bounds = self.bounds;
    CGFloat width = fmin(22.0, fmax(0.0, bounds.size.height));
    BOOL rtl = self.userInterfaceLayoutDirection == 1;
    if (rtl) bounds.origin.x += bounds.size.width - width;
    bounds.size.width = width;
    bounds.size.height = fmin(width, bounds.size.height);
    bounds.origin.y += (self.bounds.size.height - bounds.size.height) * 0.5;
    return bounds;
}
- (NSRect)cancelButtonBounds
{
    if (!_sfFlags._isSearching) return NSZeroRect;
    NSRect bounds = self.bounds;
    CGFloat width = fmin(22.0, fmax(0.0, bounds.size.height));
    BOOL rtl = self.userInterfaceLayoutDirection == 1;
    if (!rtl) bounds.origin.x += bounds.size.width - width;
    bounds.size.width = width;
    bounds.size.height = fmin(width, bounds.size.height);
    bounds.origin.y += (self.bounds.size.height - bounds.size.height) * 0.5;
    return bounds;
}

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
    if (didChange) {
        id<NSSearchFieldDelegate> delegate = self.delegate;
        SEL selector = @selector(controlTextDidChange:);
        if ([delegate respondsToSelector:selector]) {
            NSNotification *notification =
                [NSNotification notificationWithName:@"NSControlTextDidChangeNotification"
                                               object:self];
            [delegate controlTextDidChange:notification];
        }
    }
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

- (void)searchButtonClicked:(id)sender
{
    (void)sender;
    NSMenu *template = self.searchMenuTemplate;
    if (template == nil) {
        [self performSearch:sender];
        return;
    }
    NSMenu *menu = [[NSMenu alloc] initWithTitle:template.title ?: @""];
    for (NSMenuItem *item in template.itemArray)
        [menu addItem:[item copy]];
    if (menu.numberOfItems > 0 && self.recentSearches.count > 0)
        [menu addItem:[NSMenuItem separatorItem]];
    for (NSString *query in self.recentSearches) {
        NSMenuItem *item = [menu addItemWithTitle:query action:@selector(_selectRecentSearch:)
                                    keyEquivalent:@""];
        item.target = self;
        [item setRepresentedObject:query];
    }
    for (NSString *title in self.scopeButtonTitles) {
        NSMenuItem *item = [menu addItemWithTitle:title action:@selector(_selectSearchScope:)
                                    keyEquivalent:@""];
        item.target = self;
        item.tag = (NSInteger)([menu.itemArray indexOfObject:item] -
                               template.itemArray.count -
                               (self.recentSearches.count > 0 ? 1 : 0));
        item.state = item.tag == self.selectedScopeButtonIndex ? 1 : 0;
    }
    objc_setAssociatedObject(menu, &PearsSearchMenuOwnerKey, self,
                             OBJC_ASSOCIATION_ASSIGN);
    NSPoint anchor = NSMakePoint(NSMinX(self.searchButtonBounds),
                                 NSMinY(self.searchButtonBounds));
    [menu popUpMenuPositioningItem:nil atLocation:anchor inView:self];
}

- (void)mouseDown:(NSEvent *)event
{
    if (event != nil && self.searchMenuTemplate != nil) {
        NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
        if (NSPointInRect(point, self.searchButtonBounds)) {
            [self searchButtonClicked:event];
            return;
        }
    }
    [super mouseDown:event];
}

- (void)_selectRecentSearch:(NSMenuItem *)item
{
    id query = item.representedObject;
    if (![query isKindOfClass:[NSString class]]) return;
    self.stringValue = query;
    [self performSearch:item];
}

- (void)_selectSearchScope:(NSMenuItem *)item
{
    [self setSelectedScopeButtonIndex:item.tag];
}

- (void)updateCell:(id)cell
{
    if (cell == nil) return;
    if ([cell respondsToSelector:@selector(setControlView:)])
        [cell setControlView:self];
    if ([cell respondsToSelector:@selector(setStringValue:)])
        [cell setStringValue:self.stringValue ?: @""];
    SEL recentSetter = @selector(setRecentSearches:);
    SEL maximumSetter = @selector(setMaximumRecents:);
    SEL menuSetter = @selector(setSearchMenuTemplate:);
    SEL immediateSetter = @selector(setSendsSearchStringImmediately:);
    if ([cell respondsToSelector:recentSetter]) [cell setRecentSearches:self.recentSearches];
    if ([cell respondsToSelector:maximumSetter]) [cell setMaximumRecents:self.maximumRecents];
    if ([cell respondsToSelector:menuSetter]) [cell setSearchMenuTemplate:self.searchMenuTemplate];
    if ([cell respondsToSelector:immediateSetter])
        [cell setSendsSearchStringImmediately:self.sendsSearchStringImmediately];
    SEL wholeSetter = @selector(setSendsWholeSearchString:);
    if ([cell respondsToSelector:wholeSetter])
        [cell setSendsWholeSearchString:self.sendsWholeSearchString];
    SEL autosaveSetter = @selector(setRecentsAutosaveName:);
    if ([cell respondsToSelector:autosaveSetter])
        [cell setRecentsAutosaveName:self.recentsAutosaveName];
    SEL scopeTitlesSetter = @selector(setScopeButtonTitles:);
    if ([cell respondsToSelector:scopeTitlesSetter])
        [cell setScopeButtonTitles:self.scopeButtonTitles];
    SEL selectedScopeSetter = @selector(setSelectedScopeButtonIndex:);
    if ([cell respondsToSelector:selectedScopeSetter])
        [cell setSelectedScopeButtonIndex:self.selectedScopeButtonIndex];
}

- (signed char)sendAction:(SEL)action to:(id)target
{
    if (!self.sendsWholeSearchString && action != NULL && target != nil) {
        NSMutableArray *recents = [self.recentSearches mutableCopy];
        NSString *query = [self.stringValue stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (query.length != 0) {
            [recents removeObject:query];
            if (self.maximumRecents > 0) [recents insertObject:query atIndex:0];
            self.recentSearches = recents;
        }
    }
    return [super sendAction:action to:target];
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

- (void)keyDown:(NSEvent *)event
{
    if (event.type != NSEventTypeKeyDown || !self.isEnabled) {
        [super keyDown:event];
        return;
    }
    if (event.keyCode == 36 || event.keyCode == 76) {
        [self performSearch:event];
        return;
    }
    if (event.keyCode == 53) {
        [self cancelOperation:event];
        return;
    }
    [super keyDown:event];
}

@end
