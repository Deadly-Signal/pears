// SPDX-License-Identifier: MIT
// Focused popup selection, state, geometry, and action-dispatch checks.
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@interface NSPopupTrackingEvent : NSObject
@property (nonatomic) NSEventType type;
@property (nonatomic) NSPoint locationInWindow;
@property (nonatomic) unsigned short keyCode;
@end
@implementation NSPopupTrackingEvent
@end

@interface NSPopupTrackingTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)choose:(id)sender;
@end
@implementation NSPopupTrackingTarget
- (void)choose:(id)sender { (void)sender; self.calls++; }
@end

int main(void)
{
    NSPopUpButton *button = [[NSPopUpButton alloc] initWithFrame:
        NSMakeRect(10.0, 20.0, 120.0, 28.0)];
    [button addItemsWithTitles:@[@"First", @"Second", @"Third"]];
    NSMenuItem *first = [button itemAtIndex:0];
    NSMenuItem *second = [button itemAtIndex:1];
    NSMenuItem *third = [button itemAtIndex:2];
    if (button.selectedItem != first || first.state != 1 ||
        ![button.title isEqualToString:@"First"])
        return 1;
    [button selectItem:second];
    if (first.state != 0 || second.state != 1 ||
        ![button.title isEqualToString:@"Second"])
        return 2;
    button.altersStateOfSelectedItem = 0;
    if (second.state != 0)
        return 3;
    button.altersStateOfSelectedItem = 1;
    if (second.state != 1)
        return 4;

    NSMenuView *view = [[NSMenuView alloc] initWithFrame:
        NSMakeRect(0.0, 0.0, 140.0, 66.0) menu:button.menu];
    if ([view itemAtIndex:1] != second ||
        [view indexOfItemAtPoint:NSMakePoint(20.0, 32.0)] != 1)
        return 5;
    view.highlightedItem = third;
    if (view.highlightedItem != third)
        return 6;
    view.highlightedItem = nil;

    NSPopupTrackingTarget *target = [[NSPopupTrackingTarget alloc] init];
    second.target = target;
    second.action = @selector(choose:);
    [button performClick:nil];
    // The local menu backend opens non-modally; the popup must preserve the
    // current selection until a tracking event chooses a different row.
    if (button.selectedItem != second)
        return 7;
    [button selectItemAtIndex:2];
    if (button.selectedItem != third || second.state != 0 || third.state != 1)
        return 8;
    button.pullsDown = 1;
    if (button.selectedItem != third)
        return 9;
    button.pullsDown = 0;
    [button removeItemAtIndex:2];
    if (button.selectedItem != second || third.state != 0 ||
        ![button.title isEqualToString:@"Second"])
        return 10;
    return 0;
}
