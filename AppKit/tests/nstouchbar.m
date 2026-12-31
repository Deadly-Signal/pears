// SPDX-License-Identifier: MIT
// Exercises item provisioning, cache invalidation, ordering, and basic view wiring.
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface TouchBarFixtureDelegate : NSObject <NSTouchBarDelegate> {
    NSInteger _calls;
}
@property (readonly) NSInteger calls;
@end
@implementation TouchBarFixtureDelegate
- (NSInteger)calls { return _calls; }
- (id)touchBar:(NSTouchBar *)bar makeItemForIdentifier:(NSString *)identifier {
    (void)bar; _calls++;
    return [[NSButtonTouchBarItem alloc] initWithIdentifier:identifier];
}
@end

int main(void) {
    NSTouchBar *bar = [[NSTouchBar alloc] init];
    TouchBarFixtureDelegate *delegate = [[TouchBarFixtureDelegate alloc] init];
    bar.delegate = delegate;
    NSButtonTouchBarItem *button = [NSButtonTouchBarItem buttonTouchBarItemWithIdentifier:@"one" title:@"One" target:nil action:NULL];
    [bar addItem:button];
    if (bar.items.count != 1 || bar.itemIdentifiers.count != 1 || [bar itemForIdentifier:@"one"] != button) return 1;
    id provided = [bar itemForIdentifier:@"dynamic"];
    if (provided == nil || provided != [bar itemForIdentifier:@"dynamic"] || delegate.calls != 1) return 2;
    [bar insertItem:[[NSCustomTouchBarItem alloc] initWithIdentifier:@"two"] atIndex:0];
    if (![[bar.itemIdentifiers firstObject] isEqual:@"two"]) return 3;
    [bar removeItem:button];
    if (bar.items.count != 1 || [bar itemForIdentifier:@"one"] != nil) return 4;
    NSPickerTouchBarItem *picker = [NSPickerTouchBarItem pickerTouchBarItemWithIdentifier:@"pick" labels:@[@"A", @"B"] selectionMode:0 target:nil action:NULL];
    picker.selectedIndex = 1;
    if (picker.numberOfOptions != 2 || picker.selectedIndex != 1 || ![[picker labelAtIndex:1] isEqual:@"B"]) return 5;
    NSSliderTouchBarItem *slider = [[NSSliderTouchBarItem alloc] initWithIdentifier:@"slider"];
    slider.minimumValue = 2; slider.maximumValue = 8; slider.value = 12;
    if (slider.value != 8 || slider.view == nil) return 6;
    return 0;
}
