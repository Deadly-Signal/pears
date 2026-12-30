// SPDX-License-Identifier: MIT
// Fixture covers menu-backed selection, navigation, and logical tracking.
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@interface PopupArrowEvent : NSEvent {
    unsigned short _keyCode;
}
- (instancetype)initWithKeyCode:(unsigned short)keyCode;
@end

@implementation PopupArrowEvent
- (instancetype)initWithKeyCode:(unsigned short)keyCode
{
    self = [super init];
    if (self != nil)
        _keyCode = keyCode;
    return self;
}
- (NSEventType)type { return NSEventTypeKeyDown; }
- (unsigned short)keyCode { return _keyCode; }
@end

int main(void)
{
    NSPopUpButton *popup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [popup addItemsWithTitles:@[@"First", @"Second", @"Third"]];
    if (popup.numberOfItems != 3 || popup.indexOfSelectedItem != 0 ||
        ![popup.titleOfSelectedItem isEqualToString:@"First"] ||
        ![[popup itemTitleAtIndex:1] isEqualToString:@"Second"])
        return 1;

    [popup selectItemAtIndex:2];
    popup.selectedItem.tag = 73;
    if (popup.indexOfSelectedItem != 2 || popup.selectedTag != 73 ||
        ![popup.title isEqualToString:@"Third"] ||
        ![popup selectItemWithTag:73])
        return 2;

    NSMenu *replacement = [[NSMenu alloc] initWithTitle:@"Replacement"];
    NSMenuItem *only = [replacement addItemWithTitle:@"Only"
                                               action:NULL
                                        keyEquivalent:@""];
    popup.menu = replacement;
    [popup selectItem:only];
    if (popup.selectedItem != only || popup.numberOfItems != 1 ||
        ![popup.itemTitles isEqual:@[@"Only"]])
        return 3;
    [popup removeAllItems];
    if (popup.numberOfItems != 0 || popup.selectedItem != nil ||
        ![popup.title isEqualToString:@""])
        return 4;

    NSPopUpButton *navigation = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [navigation addItemsWithTitles:@[@"First", @"Disabled", @"Hidden"]];
    [navigation itemAtIndex:1].enabled = NO;
    [navigation itemAtIndex:2].hidden = YES;
    [navigation.menu addItem:[NSMenuItem separatorItem]];
    [navigation addItemWithTitle:@"Last"];
    [navigation moveDown:nil];
    if (navigation.indexOfSelectedItem != 4 || [navigation itemAtIndex:0].state != 0 ||
        navigation.selectedItem.state != 1)
        return 5;
    [navigation moveUp:nil];
    if (navigation.indexOfSelectedItem != 0)
        return 6;
    PopupArrowEvent *down = [[PopupArrowEvent alloc] initWithKeyCode:125];
    [navigation keyDown:down];
    if (navigation.indexOfSelectedItem != 4)
        return 7;
    [navigation performClick:nil];
    if (navigation.menu.highlightedItem != navigation.selectedItem)
        return 8;
    [navigation.menu cancelTracking];
    navigation.enabled = NO;
    [navigation performClick:nil];
    if (navigation.menu.highlightedItem != nil)
        return 9;
    navigation.enabled = YES;
    NSMenu *unavailable = [[NSMenu alloc] initWithTitle:@"Unavailable"];
    NSMenuItem *onlyDisabled = [unavailable addItemWithTitle:@"Disabled"
                                                       action:NULL
                                                keyEquivalent:@""];
    onlyDisabled.enabled = NO;
    navigation.menu = unavailable;
    [navigation performClick:nil];
    return navigation.menu.highlightedItem == nil ? 0 : 10;
}
