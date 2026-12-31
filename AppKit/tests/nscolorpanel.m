// SPDX-License-Identifier: MIT
// Fixture for bounded NSColorPanel state; picker UI is intentionally excluded.
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNotification.h>
#import <objc/message.h>
#import <objc/runtime.h>

static int actionCount;
static int notificationCount;

@interface PearsExternalColorPickerFixture : NSObject
- (instancetype)initWithPickerMask:(unsigned long long)mask colorPanel:(id)panel;
- (NSInteger)currentMode;
- (double)insertionOrder;
@end

@implementation PearsExternalColorPickerFixture
- (instancetype)initWithPickerMask:(unsigned long long)mask colorPanel:(id)panel
{
    (void)mask;
    (void)panel;
    return [super init];
}
- (NSInteger)currentMode { return 8; }
- (double)insertionOrder { return 0.0; }
@end

static void PanelColorDidChange(NSNotification *notification)
{
    if (notification.object == [NSColorPanel sharedColorPanel])
        notificationCount++;
}

static void PanelAction(id target, SEL action, id sender)
{
    (void)target;
    (void)action;
    (void)sender;
    actionCount++;
}

int main(void)
{
    if ([NSColorPanel sharedColorPanelExists])
        return 1;
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    if (panel == nil || panel != [NSColorPanel sharedColorPanel] ||
        ![NSColorPanel sharedColorPanelExists])
        return 2;

    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:0.75];
    panel.color = color;
    panel.mode = 3;
    panel.showsAlpha = NO;
    panel.continuous = NO;
    NSObject *actionTarget = [[NSObject alloc] init];
    panel.target = actionTarget;
    panel.action = (SEL)PanelAction;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    id observer = [center addObserverForName:NSColorPanelColorDidChangeNotification
                                      object:panel
                                       queue:nil
                                  usingBlock:^(NSNotification *notification) {
        PanelColorDidChange(notification);
    }];
    notificationCount = 0;
    actionCount = 0;
    panel.color = [NSColor colorWithCalibratedRed:0.25 green:0.45 blue:0.65 alpha:1.0];
    if (panel.color == color || panel.color.redComponent < 0.19 ||
        panel.mode != 3 || panel.showsAlpha || panel.continuous ||
        panel.target != actionTarget || panel.action != (SEL)PanelAction ||
        panel.alpha != 1.0 || actionCount != 0 || notificationCount != 0)
        return 3;

    SEL commitColorAction = sel_registerName("_sendActionAndNotification");
    void (*sendCommit)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
    sendCommit(panel, commitColorAction);
    if (actionCount != 1)
        return 17;
    sendCommit(panel, commitColorAction);
    if (actionCount != 1)
        return 18;

    SEL forceSend = sel_registerName("_forceSendAction:notification:firstResponder:");
    void (*sendNotification)(id, SEL, BOOL, BOOL, BOOL) =
        (void (*)(id, SEL, BOOL, BOOL, BOOL))objc_msgSend;
    sendNotification(panel, forceSend, NO, YES, NO);
    if (notificationCount != 1 || actionCount != 1)
        return 22;

    panel.continuous = YES;
    NSColor *lastValidColor = panel.color;
    NSColor *invalidColor = [NSColor colorWithCalibratedRed:NAN
                                                       green:0.5
                                                        blue:0.5
                                                       alpha:1.0];
    panel.color = invalidColor;
    if (panel.color != lastValidColor || actionCount != 1)
        return 16;
    panel.color = [NSColor colorWithCalibratedRed:0.3 green:0.5 blue:0.7 alpha:1.0];
    if (actionCount != 2)
        return 8;

    NSView *accessory = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    panel.accessoryView = accessory;
    if (panel.accessoryView != accessory || accessory.superview != panel.contentView)
        return 9;
    panel.accessoryView = nil;
    if (accessory.superview == panel.contentView)
        return 10;

    [NSColorPanel setPickerMode:7];
    if (panel.mode != 7)
        return 4;
    (void)[panel setColorMask:(1LL << NSColorPanelModeRGB) |
                              (1LL << NSColorPanelModeWheel)];
    if (panel.colorMask != ((1LL << NSColorPanelModeRGB) |
                            (1LL << NSColorPanelModeWheel)) ||
        panel.mode != NSColorPanelModeRGB)
        return 11;
    NSView *modeAccessory = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 32, 16)];
    panel.accessoryView = modeAccessory;
    panel.mode = NSColorPanelModeWheel;
    if (panel.mode != NSColorPanelModeWheel ||
        modeAccessory.superview != panel.contentView)
        return 12;
    panel.accessoryView = nil;
    panel.mode = NSColorPanelModeCrayon;
    if (panel.mode != NSColorPanelModeRGB)
        return 13;
    [NSColorPanel registerColorPicker:[PearsExternalColorPickerFixture class]];
    (void)[panel setColorMask:1LL << 8];
    panel.mode = 8;
    if (panel.mode != 8 ||
        [NSColorPanel colorPickerForMode:8] == nil ||
        [NSColorPanel registeredColorPickers].count == 0)
        return 23;
    [NSColorPanel unregisterColorPicker:[PearsExternalColorPickerFixture class]];
    (void)[panel setColorMask:0];
    if (panel.mode != NSColorPanelModeNone)
        return 14;
    (void)[panel setColorMask:0xff];
    if (panel.mode != NSColorPanelModeGray)
        return 15;
    panel.showsAlpha = YES;
    panel.color = [NSColor colorWithCalibratedRed:0.1 green:0.2 blue:0.3 alpha:0.4];
    if (panel.alpha < 0.39 || panel.alpha > 0.41)
        return 5;
    panel.showsAlpha = NO;
    if (panel.alpha != 1.0)
        return 6;
    panel.color = [NSColor colorWithCalibratedRed:0.4 green:0.3 blue:0.2 alpha:0.25];
    if (panel.alpha != 1.0)
        return 7;

    NSColorList *list = [[NSColorList alloc] initWithName:@"Panel fixture"];
    [panel attachColorList:list];
    [panel attachColorList:list];
    Ivar listsIvar = class_getInstanceVariable([NSColorPanel class],
                                                "_customPickerList");
    id lists = object_getIvar(panel, listsIvar);
    if (lists == nil || [lists count] != 2 ||
        [lists objectAtIndex:0] != list || [lists objectAtIndex:1] != list)
        return 19;
    [panel detachColorList:list];
    if ([lists count] != 0)
        return 20;
    [panel detachColorList:list];
    [panel detachColorList:nil];
    [center removeObserver:observer];
    return [lists count] == 0 ? 0 : 21;
}
