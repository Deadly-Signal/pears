// SPDX-License-Identifier: MIT
// Cross-link and state checks for range and choice controls.
#import <AppKit/NSSlider.h>
#import <AppKit/NSStepper.h>
#import <AppKit/NSSegmentedControl.h>
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface PearsRangeKeyEvent : NSObject
@property (nonatomic) NSEventType type;
@property (nonatomic) unsigned short keyCode;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic) NSPoint locationInWindow;
@end
@implementation PearsRangeKeyEvent
@end

int main(void)
{
    id (*callObject)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    SEL roleSelector = sel_registerName("accessibilityRoleAttribute");
    SEL valueSelector = sel_registerName("accessibilityValueAttribute");
    SEL childrenSelector = sel_registerName("accessibilityChildrenAttribute");
    SEL selectedChildrenSelector = sel_registerName("accessibilitySelectedChildrenAttribute");
    SEL performActionSelector = sel_registerName("accessibilityPerformAction:");
    SEL incrementSelector = sel_registerName("accessibilityPerformIncrement");
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
    slider.minimumValue = 2.0;
    slider.maximumValue = 8.0;
    slider.value = 20.0;
    slider.incrementValue = 1.0;
    if (slider.value != 8.0 || ![slider accessibilityPerformDecrement] ||
        slider.value != 7.0 || [slider.accessibilityValue doubleValue] != 7.0 ||
        ![callObject(slider, roleSelector) isEqual:@"AXSlider"] ||
        [callObject(slider, valueSelector) doubleValue] != 7.0)
        return 1;
    if (!((BOOL (*)(id, SEL, id))objc_msgSend)(slider, performActionSelector,
                                               @"AXIncrement") ||
        slider.value != 8.0)
        return 8;

    NSStepper *stepper = [[NSStepper alloc] initWithFrame:NSMakeRect(0, 0, 20, 30)];
    stepper.minValue = 0.0;
    stepper.maxValue = 3.0;
    stepper.increment = 1.0;
    stepper.doubleValue = 3.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 3.0 || ![stepper accessibilityPerformDecrement] ||
        stepper.doubleValue != 2.0 ||
        ![callObject(stepper, roleSelector) isEqual:@"AXIncrementor"])
        return 2;

    NSSegmentedControl *segments = [[NSSegmentedControl alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 24)];
    segments.segmentCount = 3;
    [segments setLabel:@"One" forSegment:0];
    [segments setLabel:@"Two" forSegment:1];
    [segments setLabel:@"Three" forSegment:2];
    segments.trackingMode = 0;
    segments.selectedSegment = 1;
    [segments setSelected:NO forSegment:1];
    if (segments.segmentCount != 3 || segments.selectedSegment != -1 ||
        ![segments rectForSegment:2].size.width)
        return 3;
    PearsRangeKeyEvent *mouse = [[PearsRangeKeyEvent alloc] init];
    mouse.type = NSEventTypeLeftMouseDown;
    mouse.locationInWindow = NSMakePoint(20.0, 12.0);
    [segments mouseDown:(id)mouse];
    mouse.type = NSEventTypeLeftMouseUp;
    [segments mouseUp:(id)mouse];
    if (segments.selectedSegment != 0)
        return 6;
    PearsRangeKeyEvent *key = [[PearsRangeKeyEvent alloc] init];
    key.type = NSEventTypeKeyDown;
    key.keyCode = 124;
    [segments keyDown:(id)key];
    if (segments.selectedSegment != 1 ||
        [callObject(segments, childrenSelector) count] != 3 ||
        [callObject(segments, selectedChildrenSelector) count] != 1 ||
        ![callObject(segments, roleSelector) isEqual:@"AXRadioGroup"] ||
        !((BOOL (*)(id, SEL))objc_msgSend)(segments, incrementSelector) ||
        segments.selectedSegment != 2)
        return 7;

    NSPopUpButton *popup = [[NSPopUpButton alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 24)];
    [popup addItemsWithTitles:@[@"Alpha", @"Beta", @"Gamma"]];
    popup.arrowPosition = 1;
    [popup selectItemAtIndex:1];
    if (popup.indexOfSelectedItem != 1 ||
        ![popup.titleOfSelectedItem isEqualToString:@"Beta"] ||
        popup.arrowPosition != 1 ||
        ![callObject(popup, roleSelector) isEqual:@"AXPopUpButton"] ||
        [callObject(popup, childrenSelector) count] != 3 ||
        [callObject(popup, selectedChildrenSelector) count] != 1 ||
        !((BOOL (*)(id, SEL))objc_msgSend)(popup, incrementSelector) ||
        popup.indexOfSelectedItem != 2)
        return 4;
    popup.pullsDown = 1;
    if (popup.selectedItem == nil || ![popup accessibilityValue])
        return 5;
    return 0;
}
