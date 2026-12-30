// SPDX-License-Identifier: MIT
// Search submission, clear action, bounded recents, and menu storage fixture.
#import <AppKit/NSSearchField.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>

@interface SearchActionProbe : NSObject
@property (nonatomic) NSUInteger calls;
@property (nonatomic, copy) NSString *query;
- (void)search:(id)sender;
@end

@implementation SearchActionProbe
- (void)search:(id)sender
{
    self.calls++;
    self.query = [sender stringValue];
}
@end

int main(void)
{
    NSSearchField *field = [[NSSearchField alloc] initWithFrame:NSMakeRect(4, 5, 180, 24)];
    SearchActionProbe *probe = [[SearchActionProbe alloc] init];
    field.target = probe;
    field.action = @selector(search:);
    field.maximumRecents = 2;
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Search options"];
    field.searchMenuTemplate = menu;
    if (field.searchMenuTemplate != menu || field.maximumRecents != 2 ||
        !NSEqualRects(field.searchTextBounds, field.bounds) ||
        !NSEqualRects(field.searchButtonBounds, NSZeroRect) ||
        !NSEqualRects(field.cancelButtonBounds, NSZeroRect)) return 1;

    field.stringValue = @"  pears  ";
    [field performSearch:nil];
    if (probe.calls != 1 || ![probe.query isEqualToString:@"  pears  "] ||
        ![field.recentSearches isEqual:@[@"pears"]]) return 2;
    field.sendsSearchStringImmediately = YES;
    field.stringValue = @"  pears  ";
    if (probe.calls != 1) return 6;
    field.stringValue = @"plums";
    if (probe.calls != 2 || ![probe.query isEqualToString:@"plums"]) return 7;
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
    return probe.calls == 5 ? 0 : 5;
}
