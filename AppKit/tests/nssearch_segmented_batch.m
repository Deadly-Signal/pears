// SPDX-License-Identifier: MIT
// Geometry, search-cell synchronization, and segment interaction regression.
#import <AppKit/NSSearchField.h>
#import <AppKit/NSSegmentedControl.h>
#import <AppKit/NSTextFieldCell.h>
#import <AppKit/NSEvent.h>

@interface SegmentActionProbe : NSObject
@property (nonatomic) NSUInteger calls;
- (void)activate:(id)sender;
@end

@implementation SegmentActionProbe
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSSearchField *search = [[NSSearchField alloc]
        initWithFrame:NSMakeRect(10, 4, 160, 28)];
    NSRect searchText = search.searchTextBounds;
    if (search.searchButtonBounds.size.width <= 0.0 ||
        searchText.size.width >= search.bounds.size.width ||
        !NSEqualRects(search.cancelButtonBounds, NSZeroRect))
        return 1;
    search.stringValue = @"term";
    if (search.cancelButtonBounds.size.width <= 0.0 ||
        search.searchTextBounds.size.width >= searchText.size.width)
        return 2;
    NSTextFieldCell *searchCell = [[NSTextFieldCell alloc] initTextCell:@""];
    search.recentSearches = @[@"term"];
    [search updateCell:searchCell];
    if (![searchCell.stringValue isEqualToString:@"term"])
        return 3;

    NSSegmentedControl *segments = [[NSSegmentedControl alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 24)];
    segments.segmentCount = 3;
    [segments setWidth:50.0 forSegment:0];
    [segments setWidth:30.0 forSegment:1];
    [segments setWidth:40.0 forSegment:2];
    if ([segments rectForSegment:1].origin.x != 50.0 ||
        [segments rectForSegment:2].size.width != 40.0)
        return 4;
    [segments setEnabled:NO forSegment:1];
    if ([segments isEnabledForSegment:1]) return 5;
    SegmentActionProbe *probe = [[SegmentActionProbe alloc] init];
    segments.target = probe;
    segments.action = @selector(activate:);
    segments.trackingMode = 1;
    NSEvent *down = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(10, 12) modifierFlags:0 timestamp:0
        windowNumber:0 context:nil eventNumber:1 clickCount:1 pressure:1];
    NSEvent *up = [NSEvent mouseEventWithType:NSEventTypeLeftMouseUp
        location:NSMakePoint(60, 12) modifierFlags:0 timestamp:0
        windowNumber:0 context:nil eventNumber:2 clickCount:1 pressure:1];
    [segments mouseDown:down];
    [segments mouseUp:up];
    if (probe.calls != 1 || segments.selectedSegment != 1)
        return 6;
    return 0;
}
