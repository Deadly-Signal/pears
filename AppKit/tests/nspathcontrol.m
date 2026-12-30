// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSURL.h>
#include <assert.h>

@interface PathControlTestEvent : NSEvent {
    NSPoint _testLocation;
    long long _testClickCount;
}
- (instancetype)initWithLocation:(NSPoint)location clickCount:(long long)clickCount;
@end

@implementation PathControlTestEvent
- (instancetype)initWithLocation:(NSPoint)location clickCount:(long long)clickCount
{
    self = [super init];
    if (self != nil) {
        _testLocation = location;
        _testClickCount = clickCount;
    }
    return self;
}
- (NSPoint)locationInWindow { return _testLocation; }
- (long long)clickCount { return _testClickCount; }
@end

@interface PathControlActionProbe : NSObject
@property (nonatomic) long long singleActions;
@property (nonatomic) long long doubleActions;
- (void)selectPath:(id)sender;
- (void)openPath:(id)sender;
@end

@implementation PathControlActionProbe
- (void)selectPath:(id)sender { (void)sender; self.singleActions++; }
- (void)openPath:(id)sender { (void)sender; self.doubleActions++; }
@end

@interface PathControlMenuProbe : NSMenu
@property (nonatomic) NSUInteger popupCount;
@property (nonatomic) NSPoint popupLocation;
@end

@implementation PathControlMenuProbe
- (BOOL)popUpMenuPositioningItem:(NSMenuItem *)item
                      atLocation:(NSPoint)location
                          inView:(id)view
{
    (void)item;
    (void)view;
    self.popupCount++;
    self.popupLocation = location;
    return YES;
}
@end

@interface PathControlDelegateProbe : NSObject <NSPathControlDelegate>
@property (nonatomic) NSUInteger popupNotifications;
@property (nonatomic, strong) NSMenu *notifiedMenu;
@end

@implementation PathControlDelegateProbe
- (void)pathControl:(NSPathControl *)pathControl willPopUpMenu:(NSMenu *)menu
{
    (void)pathControl;
    self.popupNotifications++;
    self.notifiedMenu = menu;
}
@end

int main(void)
{
    NSPathControl *control = [[NSPathControl alloc] initWithFrame:NSMakeRect(0, 0, 240, 24)];
    NSURL *url = [NSURL URLWithString:@"file:///Users/test/Documents"];
    NSArray *types = @[@"public.folder"];

    control.pathItems = @[];
    control.URL = url;
    control.allowedTypes = types;
    control.editable = YES;
    control.pathStyle = 1;

    assert([control.URL isEqual:url]);
    assert(control.pathItems.count >= 3);
    NSPathControlItem *leaf = [control.pathItems objectAtIndex:
        control.pathItems.count - 1];
    assert([leaf.title isEqualToString:@"Documents"]);
    assert([leaf.URL isEqual:url]);
    assert(control.allowedTypes.count == 1);
    assert(control.isEditable);
    assert(control.pathStyle == 1);

    NSPathControlItem *custom = [[NSPathControlItem alloc] init];
    custom.URL = [NSURL URLWithString:@"file:///tmp/custom"];
    custom.title = @"Custom";
    control.pathItems = @[custom];
    assert(control.URL == custom.URL || [control.URL isEqual:custom.URL]);
    assert(control.pathItems.count == 1);
    NSPathControlItem *selected = [control.pathItems objectAtIndex:0];
    assert([selected.title isEqualToString:@"Custom"]);

    control.pathStyle = NSPathStyleNavigationBar;
    assert(control.pathStyle == NSPathStyleNavigationBar);
    control.pathStyle = (NSPathStyle)99;
    assert(control.pathStyle == NSPathStyleStandard);
    PathControlActionProbe *probe = [[PathControlActionProbe alloc] init];
    control.target = probe;
    control.action = @selector(selectPath:);
    control.doubleAction = @selector(openPath:);
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(probe.singleActions == 0);
    [control mouseDragged:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(230, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(230, 12) clickCount:1]];
    assert(probe.singleActions == 0);
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(probe.singleActions == 1);
    assert(probe.doubleActions == 0);
    assert(control.clickedPathItem == custom);
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:2]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:2]];
    assert(probe.singleActions == 1);
    assert(probe.doubleActions == 1);

    PathControlMenuProbe *menu = [[PathControlMenuProbe alloc]
        initWithTitle:@"Path actions"];
    control.menu = menu;
    control.pathStyle = NSPathStylePopUp;
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(menu.popupCount == 1);
    assert(menu.popupLocation.x == 12 && menu.popupLocation.y == 12);
    assert(probe.singleActions == 1 && probe.doubleActions == 1);
    PathControlDelegateProbe *delegate = [[PathControlDelegateProbe alloc] init];
    control.delegate = delegate;
    [control mouseEntered:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseExited:nil];
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(delegate.popupNotifications == 1 && delegate.notifiedMenu == menu);

    control.enabled = NO;
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(probe.singleActions == 1);

    return 0;
}
