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
    popup.preferredEdge = 3;
    if (popup.preferredEdge != 3)
        return 26;
    if (!popup.autoenablesItems || !popup.menu.autoenablesItems)
        return 20;
    popup.autoenablesItems = 0;
    if (popup.menu.autoenablesItems)
        return 21;
    popup.autoenablesItems = 1;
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
    if (!replacement.autoenablesItems)
        return 22;
    [popup selectItem:only];
    if (popup.selectedItem != only || popup.numberOfItems != 1 ||
        ![popup.itemTitles isEqual:@[@"Only"]])
        return 3;
    [popup removeAllItems];
    if (popup.numberOfItems != 0 || popup.selectedItem != nil ||
        ![popup.title isEqualToString:@""])
        return 4;
    popup.menu = nil;
    if (popup.selectedItem != nil || popup.indexOfSelectedItem != -1 ||
        [popup indexOfItem:only] != -1 || [popup itemAtIndex:0] != nil ||
        popup.lastItem != nil)
        return 19;

    NSPopUpButton *mutations = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [mutations.menu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *disabled = [mutations.menu addItemWithTitle:@"Disabled"
                                                      action:NULL
                                               keyEquivalent:@""];
    disabled.enabled = NO;
    [mutations addItemWithTitle:@"Chosen"];
    [mutations addItemWithTitle:@"Next"];
    if (mutations.indexOfSelectedItem != 2)
        return 5;
    [mutations selectItemAtIndex:-1];
    [mutations selectItemAtIndex:mutations.numberOfItems];
    if (mutations.indexOfSelectedItem != 2)
        return 6;
    [mutations selectItemAtIndex:1];
    if (mutations.indexOfSelectedItem != 1 ||
        mutations.selectedItem != disabled ||
        ![mutations.title isEqualToString:@"Disabled"] ||
        disabled.state != 1)
        return 18;
    [mutations selectItemAtIndex:2];
    [mutations removeItemWithTitle:@"Missing"];
    if (mutations.numberOfItems != 4)
        return 7;
    [mutations removeItemAtIndex:2];
    if (mutations.indexOfSelectedItem != 3 ||
        ![mutations.titleOfSelectedItem isEqualToString:@"Next"] ||
        [mutations itemAtIndex:2].state != 0)
        return 8;
    [mutations removeItemAtIndex:3];
    if (mutations.selectedItem != nil || ![mutations.title isEqualToString:@""])
        return 9;
    [mutations insertItemWithTitle:@"Inserted" atIndex:0];
    if (mutations.indexOfSelectedItem != 0 ||
        ![mutations.titleOfSelectedItem isEqualToString:@"Inserted"])
        return 10;
    [mutations insertItemWithTitle:@"Out of range" atIndex:99];
    [mutations insertItemWithTitle:@"Negative" atIndex:-1];
    if (mutations.numberOfItems != 3)
        return 11;

    NSPopUpButton *navigation = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [navigation addItemsWithTitles:@[@"First", @"Disabled", @"Hidden"]];
    [navigation itemAtIndex:1].enabled = NO;
    [navigation itemAtIndex:2].hidden = YES;
    [navigation.menu addItem:[NSMenuItem separatorItem]];
    [navigation addItemWithTitle:@"Last"];
    [navigation moveDown:nil];
    if (navigation.indexOfSelectedItem != 4 || [navigation itemAtIndex:0].state != 0 ||
        navigation.selectedItem.state != 1)
        return 12;
    [navigation moveUp:nil];
    if (navigation.indexOfSelectedItem != 0)
        return 13;
    PopupArrowEvent *down = [[PopupArrowEvent alloc] initWithKeyCode:125];
    [navigation keyDown:down];
    if (navigation.indexOfSelectedItem != 4)
        return 14;
    [navigation performClick:nil];
    if (navigation.menu.highlightedItem != navigation.selectedItem)
        return 15;
    [navigation.menu cancelTracking];
    navigation.enabled = NO;
    [navigation performClick:nil];
    if (navigation.menu.highlightedItem != nil)
        return 16;
    navigation.enabled = YES;
    navigation.pullsDown = 1;
    if (!navigation.pullsDown || navigation.indexOfSelectedItem != 4 ||
        ![navigation.title isEqualToString:@"Last"])
        return 23;
    navigation.pullsDown = -1;
    if (!navigation.pullsDown)
        return 24;
    navigation.pullsDown = 0;
    if (navigation.pullsDown || navigation.indexOfSelectedItem != 4 ||
        ![navigation.title isEqualToString:@"Last"])
        return 25;
    NSMenu *unavailable = [[NSMenu alloc] initWithTitle:@"Unavailable"];
    NSMenuItem *onlyDisabled = [unavailable addItemWithTitle:@"Disabled"
                                                       action:NULL
                                                keyEquivalent:@""];
    onlyDisabled.enabled = NO;
    navigation.menu = unavailable;
    [navigation performClick:nil];
    return navigation.menu.highlightedItem == nil ? 0 : 17;
}
