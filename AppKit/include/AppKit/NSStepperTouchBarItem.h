// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBar.h>
@class NSFormatter;
@interface NSStepperTouchBarItem : NSTouchBarItem {
@private
    id _stepperView;
    __weak id target;
    SEL action;
    NSString *_customizationLabel;
}
+ (instancetype)stepperTouchBarItemWithIdentifier:(NSString *)identifier formatter:(NSFormatter *)formatter;
+ (instancetype)stepperTouchBarItemWithIdentifier:(NSString *)identifier drawingHandler:(id)handler;
@property (readonly) NSFormatter *formatter;
@property double maxValue;
@property double minValue;
@property double increment;
@property double value;
@property (weak) id target;
@property SEL action;
@property (copy) NSString *customizationLabel;
@end
