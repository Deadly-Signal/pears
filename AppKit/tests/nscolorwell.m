// SPDX-License-Identifier: MIT
// Cross-link and exercise NSColorWell state alongside the NSControl slice.
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSEvent.h>
#import "../src/NSColorWellPrivate.h"
#import <objc/runtime.h>

@interface NSColorWellVisualProviderProbe : NSObject
@property (nonatomic, strong) NSColor *color;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic) BOOL active;
@property (nonatomic) BOOL enabled;
@property (nonatomic) BOOL bordered;
@property (nonatomic) signed char showsMixedState;
@property (nonatomic) signed char supportsAlpha;
@property (nonatomic) long long style;
@property (nonatomic) BOOL needsDisplay;
- (void)setNeedsDisplay:(BOOL)needsDisplay;
@end

@implementation NSColorWellVisualProviderProbe
- (void)setNeedsDisplay:(BOOL)needsDisplay { _needsDisplay = needsDisplay; }
@end

@interface NSColorWellDropPasteboardProbe : NSPasteboard
@property (nonatomic, copy) NSString *availableType;
@property (nonatomic, strong) id droppedValue;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (id)propertyListForType:(NSString *)type;
@end

@implementation NSColorWellDropPasteboardProbe
- (NSString *)availableTypeFromArray:(NSArray *)types
{
    return [types containsObject:self.availableType] ? self.availableType : nil;
}
- (id)propertyListForType:(NSString *)type
{
    return [type isEqualToString:self.availableType] ? self.droppedValue : nil;
}
@end

@interface NSColorWellDropInfoProbe : NSObject
@property (nonatomic, strong) NSPasteboard *draggingPasteboard;
@property (nonatomic) NSPoint draggingLocation;
@property (nonatomic) unsigned long long draggingSourceOperationMask;
@end
@implementation NSColorWellDropInfoProbe
@end

@interface NSColorWellActionProbe : NSObject {
@public
    NSUInteger actionCount;
}
- (void)colorChanged:(id)sender;
@end

@implementation NSColorWellActionProbe
- (void)colorChanged:(id)sender
{
    (void)sender;
    actionCount++;
}
@end

int main(void)
{
    NSColorWell *well = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 24, 24)];
    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:1.0];
    if (well == nil || !well.isEnabled || !well.isBordered || well.isActive)
        return 1;
    well.color = color;
    if (well.color != color && well.color.redComponent != color.redComponent)
        return 2;
    NSColorWellVisualProviderProbe *provider =
        [[NSColorWellVisualProviderProbe alloc] init];
    Ivar providerIvar = class_getInstanceVariable([NSColorWell class],
                                                   "_visualProvider");
    if (providerIvar == NULL)
        return 34;
    object_setIvar(well, providerIvar, provider);
    [well setNeedsDisplay:YES];
    if (provider.color.redComponent != color.redComponent ||
        !provider.enabled || !provider.bordered || provider.active ||
        !provider.needsDisplay)
        return 35;
    [well setNeedsDisplay:NO];
    if (provider.needsDisplay)
        return 36;
    object_setIvar(well, providerIvar, nil);
    well.supportsAlpha = YES;
    well.bordered = NO;
    [well activate:YES];
    if (well.isBordered || !well.isActive || well.objectValue == nil)
        return 3;

    NSColorWellActionProbe *probe = [[NSColorWellActionProbe alloc] init];
    well.target = probe;
    well.action = @selector(colorChanged:);
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    if (panel.target != well || panel.action == NULL || panel.contentView == nil)
        return 4;
    if (!panel.showsAlpha)
        return 18;
    [well setNeedsDisplay:NO];
    if (well.needsDisplay)
        return 33;
    NSColor *programmaticColor =
        [NSColor colorWithCalibratedRed:0.25 green:0.55 blue:0.75 alpha:1.0];
    well.color = programmaticColor;
    if (panel.color.redComponent != programmaticColor.redComponent ||
        panel.color.greenComponent != programmaticColor.greenComponent ||
        probe->actionCount != 0 || !well.needsDisplay)
        return 31;
    NSColor *continuousColor =
        [NSColor colorWithCalibratedRed:0.7 green:0.1 blue:0.3 alpha:1.0];
    panel.color = continuousColor;
    if (probe->actionCount != 1 ||
        well.color.redComponent != continuousColor.redComponent)
        return 5;

    well.continuous = NO;
    NSColor *deferredColor =
        [NSColor colorWithCalibratedRed:0.1 green:0.7 blue:0.3 alpha:1.0];
    panel.color = deferredColor;
    if (probe->actionCount != 1 ||
        well.color.greenComponent != deferredColor.greenComponent)
        return 6;
    [well deactivate];
    if (probe->actionCount != 2 || panel.target != nil)
        return 7;

    well.supportsAlpha = NO;
    well.color = [NSColor colorWithCalibratedRed:0.1 green:0.2 blue:0.3 alpha:0.25];
    if (well.color.alphaComponent != 1.0)
        return 8;
    NSImage *patternImage = [[NSImage alloc] initWithSize:NSMakeSize(4, 4)];
    well.supportsAlpha = YES;
    well.color = [[NSColor colorWithPatternImage:patternImage]
        colorWithAlphaComponent:0.25];
    NSColor *otherPatternAlpha = [[NSColor colorWithPatternImage:patternImage]
        colorWithAlphaComponent:0.75];
    well.color = otherPatternAlpha;
    if (well.color.alphaComponent != 0.75)
        return 37;
    well.showsMixedState = YES;
    well.orderColorPanelOnActivate = YES;
    well.image = [[NSImage alloc] initWithSize:NSMakeSize(8, 8)];
    if (!well.showsMixedState || !well.orderColorPanelOnActivate ||
        well.image == nil)
        return 9;
    long long style = well.colorWellStyle;
    well.colorWellStyle = 1;
    if (well.colorWellStyle != 1)
        return 21;
    well.colorWellStyle = style;
    if (well.colorWellStyle != style)
        return 21;
    NSColor *takenColor =
        [NSColor colorWithCalibratedRed:0.35 green:0.45 blue:0.55 alpha:1.0];
    [well takeColorFrom:takenColor];
    if (well.color.blueComponent != takenColor.blueComponent ||
        probe->actionCount != 3)
        return 22;
    if ([well _takeColorFromAndSendActionIfContinuous:takenColor] != well ||
        probe->actionCount != 3)
        return 23;
    NSColor *explicitActionColor =
        [NSColor colorWithCalibratedRed:0.65 green:0.25 blue:0.45 alpha:1.0];
    if ([well _takeColorFromDoAction:explicitActionColor] != well ||
        probe->actionCount != 4 ||
        well.color.redComponent != explicitActionColor.redComponent)
        return 27;
    if ([well _takeColorFromDoAction:@"not a color"] != nil ||
        probe->actionCount != 4)
        return 28;

    NSColorWellDropPasteboardProbe *dropPasteboard =
        [[NSColorWellDropPasteboardProbe alloc] init];
    dropPasteboard.availableType = @"NSColor";
    NSColor *droppedColor =
        [NSColor colorWithCalibratedRed:0.9 green:0.25 blue:0.4 alpha:1.0];
    dropPasteboard.droppedValue = droppedColor;
    NSColorWellDropInfoProbe *dropInfo =
        [[NSColorWellDropInfoProbe alloc] init];
    dropInfo.draggingPasteboard = dropPasteboard;
    dropInfo.draggingLocation = NSMakePoint(9, 11);
    dropInfo.draggingSourceOperationMask = 4 | 1;
    if ([well draggingEntered:dropInfo] != 4 ||
        ![well performDragOperation:dropInfo] ||
        well.color.redComponent != droppedColor.redComponent ||
        probe->actionCount != 4)
        return 24;
    dropInfo.draggingSourceOperationMask = 1;
    if ([well draggingEntered:dropInfo] != 0)
        return 29;
    dropInfo.draggingSourceOperationMask = 4 | 1;
    dropPasteboard.availableType = @"public.text";
    if ([well draggingEntered:dropInfo] != 0 ||
        [well performDragOperation:dropInfo])
        return 25;
    dropPasteboard.availableType = @"NSColor";
    dropPasteboard.droppedValue = @"not a color";
    if ([well performDragOperation:dropInfo])
        return 26;
    dropPasteboard.droppedValue = droppedColor;
    well.enabled = NO;
    if ([well draggingEntered:dropInfo] != 0 ||
        [well performDragOperation:dropInfo])
        return 30;
    well.enabled = YES;

    long long originalMask = panel.colorMask;
    (void)[panel setColorMask:(1LL << NSColorPanelModeCMYK) |
                              (1LL << NSColorPanelModeHSB)];
    panel.mode = NSColorPanelModeCMYK;
    if (panel.mode != NSColorPanelModeCMYK ||
        panel.colorMask != ((1LL << NSColorPanelModeCMYK) |
                            (1LL << NSColorPanelModeHSB)))
        return 10;
    (void)[panel setColorMask:1LL << NSColorPanelModeHSB];
    if (panel.mode != NSColorPanelModeHSB)
        return 11;
    (void)[panel setColorMask:originalMask];
    panel.mode = NSColorPanelModeRGB;
    panel.maximumLinearExposure = 8.0;
    if (panel.maximumLinearExposure != 8.0)
        return 12;

    NSColorWell *secondWell = [[NSColorWell alloc] initWithFrame:
        NSMakeRect(30, 0, 24, 24)];
    NSColor *secondInitial = [NSColor colorWithCalibratedRed:0.8 green:0.2
                                                         blue:0.1 alpha:1.0];
    secondWell.color = secondInitial;
    secondWell.supportsAlpha = YES;
    [secondWell activate:YES];
    if (!well.isActive || !secondWell.isActive ||
        well.color.redComponent != secondInitial.redComponent ||
        !panel.showsAlpha)
        return 13;
    NSColor *inactiveProgrammaticColor =
        [NSColor colorWithCalibratedRed:0.3 green:0.6 blue:0.2 alpha:1.0];
    well.color = inactiveProgrammaticColor;
    if (panel.color.redComponent != secondInitial.redComponent ||
        panel.color.greenComponent != secondInitial.greenComponent)
        return 32;
    secondWell.supportsAlpha = NO;
    if (panel.showsAlpha)
        return 19;
    secondWell.supportsAlpha = YES;
    if (!panel.showsAlpha)
        return 20;
    NSColor *sharedColor = [NSColor colorWithCalibratedRed:0.15 green:0.35
                                                       blue:0.85 alpha:1.0];
    panel.color = sharedColor;
    if (well.color.blueComponent != sharedColor.blueComponent ||
        secondWell.color.blueComponent != sharedColor.blueComponent)
        return 14;
    [secondWell deactivate];
    if (!well.isActive || panel.target != well || !panel.showsAlpha)
        return 15;

    [NSColorWell _deactivateAllColorWells];
    if (well.isActive || secondWell.isActive || panel.target != nil ||
        panel.showsAlpha)
        return 16;

    NSEvent *activateKey = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0.0 windowNumber:0
        context:nil characters:@" " charactersIgnoringModifiers:@" "
        isARepeat:0 keyCode:49];
    [well keyDown:activateKey];
    if (!well.isActive || panel.target != well)
        return 38;
    NSEvent *cancelKey = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0.0 windowNumber:0
        context:nil characters:@"\033" charactersIgnoringModifiers:@"\033"
        isARepeat:0 keyCode:53];
    [well keyDown:cancelKey];
    if (well.isActive || panel.target != nil)
        return 39;
    well.enabled = NO;
    return well.isActive ? 17 : 0;
}
