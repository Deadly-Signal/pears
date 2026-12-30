// SPDX-License-Identifier: MIT
// Focused NSButton title storage and presentation-state fixture.
#import <AppKit/NSButton.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSAttributedString.h>

int main(void)
{
    NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
    if (button == nil || !button.isBordered || button.isTransparent)
        return 1;
    if (button.buttonType != NSButtonTypeMomentaryPushIn)
        return 25;
    button.buttonType = NSButtonTypeToggle;
    if (button.buttonType != NSButtonTypeToggle)
        return 26;
    button.state = 0;
    [button performClick:nil];
    if (button.state != 1)
        return 28;
    [button performClick:nil];
    if (button.state != 0)
        return 29;
    button.buttonType = NSButtonTypeRadio;
    [button performClick:nil];
    [button performClick:nil];
    if (button.state != 1)
        return 30;
    NSView *group = [[NSView alloc] initWithFrame:NSZeroRect];
    NSButton *radioPeer = [[NSButton alloc] initWithFrame:NSZeroRect];
    radioPeer.buttonType = NSButtonTypeRadio;
    radioPeer.action = button.action;
    radioPeer.state = 1;
    [group addSubview:button];
    [group addSubview:radioPeer];
    [button performClick:nil];
    if (button.state != 1 || radioPeer.state != 0)
        return 33;
    NSButton *unrelatedRadio = [[NSButton alloc] initWithFrame:NSZeroRect];
    unrelatedRadio.buttonType = NSButtonTypeRadio;
    unrelatedRadio.state = 1;
    [group addSubview:unrelatedRadio];
    button.alwaysEnablesRadioButtonExclusivity = NO;
    [button performClick:nil];
    if (unrelatedRadio.state != 1)
        return 34;
    button.alwaysEnablesRadioButtonExclusivity = YES;
    if (!button.alwaysEnablesRadioButtonExclusivity)
        return 35;
    [button performClick:nil];
    if (unrelatedRadio.state != 0)
        return 36;
    button.buttonType = (NSButtonType)99;
    if (button.buttonType != NSButtonTypeMomentaryPushIn)
        return 27;

    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"Styled"];
    button.attributedTitle = styled;
    if (![button.title isEqualToString:@"Styled"] ||
        ![button.attributedTitle.string isEqualToString:@"Styled"])
        return 2;
    button.title = @"Plain";
    if (![button.title isEqualToString:@"Plain"] ||
        ![button.attributedTitle.string isEqualToString:@"Plain"])
        return 3;

    button.attributedAlternateTitle = styled;
    if (![button.alternateTitle isEqualToString:@"Styled"] ||
        ![button.attributedAlternateTitle.string isEqualToString:@"Styled"])
        return 4;
    button.alternateTitle = @"Alternate";
    if (![button.attributedAlternateTitle.string isEqualToString:@"Alternate"])
        return 5;

    button.transparent = YES;
    if (!button.isTransparent)
        return 6;
    button.bordered = NO;
    if (button.isBordered)
        return 7;
    button.transparent = NO;
    if (button.isTransparent)
        return 8;
    if (button.imageScaling != NSImageScaleProportionallyDown)
        return 20;
    button.imageScaling = NSImageScaleAxesIndependently;
    if (button.imageScaling != NSImageScaleAxesIndependently)
        return 21;
    button.imageScaling = NSImageScaleNone;
    if (button.imageScaling != NSImageScaleNone)
        return 22;
    button.imageScaling = NSImageScaleProportionallyUpOrDown;
    if (button.imageScaling != NSImageScaleProportionallyUpOrDown)
        return 23;
    button.imageScaling = (NSImageScaling)99;
    if (button.imageScaling != NSImageScaleProportionallyDown)
        return 24;
    button.showsBorderOnlyWhileMouseInside = YES;
    if (!button.showsBorderOnlyWhileMouseInside)
        return 18;
    button.showsBorderOnlyWhileMouseInside = NO;
    if (button.showsBorderOnlyWhileMouseInside)
        return 19;
    [button highlight:YES];
    [button highlight:NO];
    if (button.state != 0 || button.allowsMixedState)
        return 9;
    button.state = -1;
    if (button.state != 0)
        return 10;
    button.allowsMixedState = YES;
    [button setNextState];
    if (button.state != 1)
        return 11;
    [button setNextState];
    if (button.state != -1)
        return 12;
    [button setNextState];
    if (button.state != 0)
        return 13;
    button.allowsMixedState = NO;
    float delay = 0.0f;
    float interval = 0.0f;
    [button setPeriodicDelay:0.25f interval:0.05f];
    [button getPeriodicDelay:&delay interval:&interval];
    if (delay != 0.25f || interval != 0.05f)
        return 14;
    button.periodicDelay = 0.4;
    if (button.periodicDelay != 0.4 || button.periodicInterval != 0.05)
        return 15;
    button.keyEquivalent = @"x";
    button.keyEquivalentModifierMask = NSEventModifierFlagCommand;
    if (![button.keyEquivalent isEqualToString:@"x"] ||
        button.keyEquivalentModifierMask != NSEventModifierFlagCommand)
        return 16;
    button.keyEquivalent = nil;
    if (button.keyEquivalent.length != 0)
        return 17;
    NSSound *sound = [[NSSound alloc] initWithData:[NSData data]];
    button.sound = sound;
    if (button.sound != sound)
        return 31;
    button.sound = nil;
    if (button.sound != nil)
        return 32;
    return 0;
}
