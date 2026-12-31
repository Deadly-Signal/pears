// SPDX-License-Identifier: MIT
// Search submission, clear action, bounded recents, and menu storage fixture.
#import <AppKit/NSSearchField.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>

@interface SearchActionProbe : NSObject
@property (nonatomic) NSUInteger calls;
@property (nonatomic, copy) NSString *query;
@property (nonatomic) NSUInteger visibilityCalls;
@property (nonatomic) signed char permitsVisibilityChange;
@property (nonatomic) NSInteger scopeChanges;
@property (nonatomic) NSInteger selectedScope;
- (void)search:(id)sender;
@end

@implementation SearchActionProbe
- (void)search:(id)sender
{
    self.calls++;
    self.query = [sender stringValue];
}
- (signed char)searchField:(id)searchField shouldChangeCancelButtonVisibility:(signed char)visibility
{
    (void)searchField;
    (void)visibility;
    self.visibilityCalls++;
    return self.permitsVisibilityChange;
}
- (void)searchField:(id)searchField didChangeScopeState:(NSInteger)selectedScope
{
    (void)searchField;
    self.scopeChanges++;
    self.selectedScope = selectedScope;
}
@end

int main(void)
{
    NSSearchField *field = [[NSSearchField alloc] initWithFrame:NSMakeRect(4, 5, 180, 24)];
    SearchActionProbe *probe = [[SearchActionProbe alloc] init];
    field.target = probe;
    field.action = @selector(search:);
    field.delegate = (id<NSSearchFieldDelegate>)probe;
    probe.permitsVisibilityChange = 1;
    field.maximumRecents = 2;
    field.recentSearches = @[@" pears ", @"", @"plums", @"pears", @42, @"apples"];
    if (![field.recentSearches isEqual:@[@"pears", @"plums"]]) return 11;
    field.maximumRecents = 1;
    if (![field.recentSearches isEqual:@[@"pears"]]) return 12;
    field.maximumRecents = 2;
    field.recentSearches = @[@"pears", @"plums"];
    field.maximumRecents = 0;
    if (field.recentSearches.count != 0) return 13;
    field.maximumRecents = 2;
    NSString *autosaveName = [NSString stringWithFormat:@"NSSearchFieldTest-%p", field];
    field.recentsAutosaveName = autosaveName;
    field.recentSearches = @[@"saved", @"older"];
    NSSearchField *restoredField = [[NSSearchField alloc] initWithFrame:NSZeroRect];
    restoredField.maximumRecents = 1;
    restoredField.recentsAutosaveName = autosaveName;
    if (![restoredField.recentSearches isEqual:@[@"saved"]]) return 16;
    restoredField.recentsAutosaveName = nil;
    field.recentsAutosaveName = nil;
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Search options"];
    field.searchMenuTemplate = menu;
    if (field.searchMenuTemplate != menu || field.maximumRecents != 2 ||
        !NSEqualRects(field.searchTextBounds, field.bounds) ||
        !NSEqualRects(field.searchButtonBounds, NSZeroRect) ||
         !NSEqualRects(field.cancelButtonBounds, NSZeroRect)) return 1;
    field.scopeButtonTitles = @[@"All", @"Recent"];
    field.selectedScopeButtonIndex = 1;
    if (probe.scopeChanges != 1 || probe.selectedScope != 1 ||
        field.selectedScopeButtonIndex != 1) return 14;
    field.scopeButtonTitles = @[@"All"];
    if (field.selectedScopeButtonIndex != -1 || probe.scopeChanges != 2 ||
        probe.selectedScope != -1) return 15;
    field.scopeButtonTitles = @[@"All", @"Recent"];

    field.stringValue = @"  pears  ";
    if (probe.visibilityCalls != 1) return 8;
    [field performSearch:nil];
    if (probe.calls != 1 || ![probe.query isEqualToString:@"  pears  "] ||
        ![field.recentSearches isEqual:@[@"pears"]]) return 2;
    field.sendsSearchStringImmediately = YES;
    field.stringValue = @"  pears  ";
    if (probe.calls != 1) return 6;
    field.stringValue = @"plums";
    if (probe.calls != 2 || probe.visibilityCalls != 2 ||
        ![probe.query isEqualToString:@"plums"]) return 7;
    field.sendsSearchStringImmediately = NO;
    field.stringValue = @"apples";
    [field performSearch:nil];
    field.stringValue = @"oranges";
    [field performSearch:nil];
    if (![field.recentSearches isEqual:@[@"oranges", @"apples"]] ||
        probe.calls != 4) return 3;
    [field cancelOperation:nil];
    if (field.stringValue.length != 0 || probe.calls != 5) return 4;
    [field cancelOperation:nil];
    if (probe.calls != 5) return 5;

    field.stringValue = @"veto";
    probe.permitsVisibilityChange = 0;
    field.stringValue = @"";
    field.stringValue = @"";
    if (probe.visibilityCalls != 8) return 9;
    probe.permitsVisibilityChange = 1;
    field.stringValue = @"";
    return probe.visibilityCalls == 9 ? 0 : 10;
}
