// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <AppKit/NSPathComponentCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSURL.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#include <assert.h>
#include <stdint.h>

@interface NSPathControlItem (PathControlURLFixture)
- (void)setURL:(NSURL *)URL;
@end

@interface PathControlTestEvent : NSEvent {
    NSPoint _testLocation;
    long long _testClickCount;
    NSEventType _testType;
    unsigned short _testKeyCode;
}
- (instancetype)initWithLocation:(NSPoint)location clickCount:(long long)clickCount;
- (instancetype)initWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

@implementation PathControlTestEvent
- (instancetype)initWithLocation:(NSPoint)location clickCount:(long long)clickCount
{
    self = [self initWithType:NSEventTypeLeftMouseDown keyCode:0];
    if (self != nil) {
        _testLocation = location;
        _testClickCount = clickCount;
    }
    return self;
}
- (instancetype)initWithType:(NSEventType)type keyCode:(unsigned short)keyCode
{
    self = [super init];
    if (self != nil) {
        _testType = type;
        _testKeyCode = keyCode;
    }
    return self;
}
- (NSEventType)type { return _testType; }
- (unsigned short)keyCode { return _testKeyCode; }
- (NSUInteger)modifierFlags { return 0; }
- (NSPoint)locationInWindow { return _testLocation; }
- (long long)clickCount { return _testClickCount; }
@end

@interface NSPathControl (PathControlKeyboardFixture)
- (void)keyDown:(NSEvent *)event;
- (id)clickedPathComponentCell;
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

@interface PathControlImageProbe : NSImage
@property (nonatomic) NSUInteger drawCount;
@property (nonatomic) NSRect lastDrawRect;
@end

@implementation PathControlImageProbe
- (instancetype)init
{
    return [super initWithSize:NSMakeSize(32.0, 16.0)];
}
- (void)drawInRect:(NSRect)rect fromRect:(NSRect)fromRect
         operation:(NSCompositingOperation)operation fraction:(double)fraction
{
    (void)fromRect;
    (void)operation;
    (void)fraction;
    self.drawCount++;
    self.lastDrawRect = rect;
}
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
@property (nonatomic) NSUInteger displayNotifications;
@property (nonatomic, strong) NSPathControlItem *displayedItem;
@end

@implementation PathControlDelegateProbe
- (void)pathControl:(NSPathControl *)pathControl willPopUpMenu:(NSMenu *)menu
{
    (void)pathControl;
    self.popupNotifications++;
    self.notifiedMenu = menu;
}
- (void)pathControl:(NSPathControl *)pathControl
 willDisplayPathItem:(NSPathControlItem *)pathItem
{
    (void)pathControl;
    self.displayNotifications++;
    self.displayedItem = pathItem;
    pathItem.title = @"Delegate title";
}
@end

@interface PathControlPasteboardProbe : NSPasteboard
@property (nonatomic, copy) NSString *availableType;
@property (nonatomic, strong) id propertyList;
@property (nonatomic, copy) NSString *string;
- (NSString *)availableTypeFromArray:(NSArray *)types;
- (id)propertyListForType:(NSString *)type;
- (NSString *)stringForType:(NSString *)type;
@end
@implementation PathControlPasteboardProbe
- (NSString *)availableTypeFromArray:(NSArray *)types
{
    return [types containsObject:self.availableType] ? self.availableType : nil;
}
- (id)propertyListForType:(NSString *)type
{
    return [type isEqualToString:self.availableType] ? self.propertyList : nil;
}
- (NSString *)stringForType:(NSString *)type
{
    return [type isEqualToString:self.availableType] ? self.string : nil;
}
@end

@interface PathControlDraggingInfoProbe : NSObject
@property (nonatomic, strong) NSPasteboard *draggingPasteboard;
@property (nonatomic) NSPoint draggingLocation;
@property (nonatomic) unsigned long long draggingSourceOperationMask;
@end
@implementation PathControlDraggingInfoProbe
@end

@interface PathControlTrackingProbe : NSPathControl
@property (nonatomic) BOOL trackingWindowAvailable;
@property (nonatomic) NSUInteger trackingAddCount;
@property (nonatomic) NSUInteger trackingRemoveCount;
@property (nonatomic) NSRect lastTrackingRect;
@end

@interface NSPathControl (PathControlTrackingFixture)
- (void)setFrame:(NSRect)frame;
- (NSWindow *)window;
- (NSInteger)addTrackingRect:(NSRect)rect owner:(id)owner
                    userData:(void *)userData assumeInside:(BOOL)assumeInside;
- (void)removeTrackingRect:(NSInteger)tag;
@end

@implementation PathControlTrackingProbe
- (NSWindow *)window
{
    return self.trackingWindowAvailable ? (NSWindow *)self : nil;
}
- (NSInteger)addTrackingRect:(NSRect)rect owner:(id)owner
                    userData:(void *)userData assumeInside:(BOOL)assumeInside
{
    (void)owner;
    (void)userData;
    (void)assumeInside;
    self.trackingAddCount++;
    self.lastTrackingRect = rect;
    return (NSInteger)self.trackingAddCount;
}
- (void)removeTrackingRect:(NSInteger)tag
{
    if (tag != 0)
        self.trackingRemoveCount++;
}
@end

int main(void)
{
    NSPathComponentCell *componentCell = [[NSPathComponentCell alloc]
        initTextCell:@"Component"];
    NSURL *componentURL = [NSURL fileURLWithPath:@"/tmp/component"];
    componentCell.URL = componentURL;
    [componentCell _setIsFirstItem:YES];
    [componentCell _setIsLastItem:YES];
    [componentCell _setCurrentWidth:64.0];
    assert([componentCell.URL isEqual:componentURL]);
    assert([componentCell _isFirstItem] && [componentCell _isLastItem]);
    assert([componentCell _currentWidth] == 64.0);
    assert([componentCell _fullWidth] >= [componentCell _minWidth]);
    NSPathControlItem *cellItem = [NSPathControlItem itemWithCell:componentCell];
    assert(cellItem.pathComponentCell == componentCell);
    assert([cellItem.URL isEqual:componentURL]);

    PathControlTrackingProbe *trackingControl = [[PathControlTrackingProbe alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 24)];
    NSPathControl *control = trackingControl;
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
    assert([control.URL isEqual:url]);
    assert([control.pathItems.lastObject URL] != nil);

    id staleCell = @"stale-cell";
    control.pathComponentCells = @[staleCell, staleCell, staleCell];
    NSURL *normalizedURL = [NSURL URLWithString:@"file:///Users/test/Projects/../Documents/"];
    control.URL = normalizedURL;
    assert([control.URL isEqual:[NSURL URLWithString:@"file:///Users/test/Documents"]]);
    assert(control.pathItems.count == 4);
    assert([control.pathItems.firstObject URL].path.length == 1);
    assert([control.pathItems.lastObject URL].path.length > 1);
    assert(control.pathComponentCells.count == 0);
    NSURL *rootURL = [NSURL URLWithString:@"file:///"];
    control.URL = rootURL;
    assert(control.pathItems.count == 1);
    assert([control.pathItems.lastObject URL].path.length == 1);
    control.URL = nil;
    assert(control.URL == nil && control.pathItems.count == 0);

    NSPathControlItem *custom = [[NSPathControlItem alloc] init];
    custom.URL = [NSURL URLWithString:@"file:///tmp/custom"];
    custom.title = @"Custom";
    PathControlImageProbe *componentImage = [[PathControlImageProbe alloc] init];
    custom.image = componentImage;
    control.pathItems = @[custom];
    assert(control.URL == custom.URL || [control.URL isEqual:custom.URL]);
    assert(control.pathItems.count == 1);
    assert([control.pathItems.lastObject isEqual:custom]);
    NSPathControlItem *selected = [control.pathItems objectAtIndex:0];
    assert([selected.title isEqualToString:@"Custom"] && selected.image == componentImage);
    NSPathControlItem *preceding = [[NSPathControlItem alloc] init];
    preceding.URL = [NSURL URLWithString:@"file:///tmp"];
    preceding.title = @"tmp";
    control.pathItems = @[preceding, custom];
    assert([control.URL isEqual:custom.URL]);
    assert([control.pathItems.lastObject isEqual:custom]);
    control.pathItems = @[custom, preceding];
    assert([control.URL isEqual:preceding.URL]);
    assert([control.pathItems.lastObject isEqual:preceding]);
    control.pathItems = @[custom];
    assert([control.URL isEqual:custom.URL]);
    id customCell = @"custom-cell";
    control.pathComponentCells = @[customCell];
    control.pathItems = @[preceding, custom];
    assert(control.pathComponentCells.count == 1);
    assert(control.pathComponentCells.firstObject == customCell);
    control.pathItems = @[preceding];
    assert(control.pathComponentCells.count == 1);
    control.pathItems = @[];
    assert(control.pathComponentCells.count == 0);

    control.pathItems = @[];
    assert(control.URL == nil);
    assert(control.pathItems.count == 0);
    control.pathItems = @[custom];
    PathControlDelegateProbe *displayDelegate = [[PathControlDelegateProbe alloc] init];
    control.delegate = displayDelegate;
    uint8_t pixels[240 * 24 * 4] = {0};
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = CGBitmapContextCreate(pixels, 240, 24, 8, 240 * 4,
        colorSpace, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    NSGraphicsContext *graphics = [[NSGraphicsContext alloc] initWithCGContext:bitmap];
    [NSGraphicsContext setCurrentContext:graphics];
    [control drawRect:control.bounds];
    [NSGraphicsContext setCurrentContext:nil];
    CGContextRelease(bitmap);
    assert(displayDelegate.displayNotifications == 1);
    assert(displayDelegate.displayedItem == custom);
    assert([custom.title isEqualToString:@"Delegate title"]);
    assert(componentImage.drawCount == 1 && componentImage.lastDrawRect.size.width <= 16.0 &&
           componentImage.lastDrawRect.size.height <= 16.0);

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
    assert(control.clickedPathItem == custom);
    control.pathItems = @[];
    assert(control.clickedPathItem == nil);
    assert([control clickedPathComponentCell] == nil);
    control.pathItems = @[custom];

    NSPathControlItem *rootItem = [[NSPathControlItem alloc] init];
    rootItem.title = @"Root";
    NSPathControlItem *middleItem = [[NSPathControlItem alloc] init];
    middleItem.title = @"Middle";
    NSPathControlItem *leafItem = [[NSPathControlItem alloc] init];
    leafItem.title = @"Leaf";
    id rootCell = @"root-cell";
    id middleCell = @"middle-cell";
    id leafCell = @"leaf-cell";
    control.pathStyle = NSPathStyleStandard;
    control.pathItems = @[rootItem, middleItem, leafItem];
    control.pathComponentCells = @[rootCell, middleCell, leafCell];
    assert([control acceptsFirstResponder]);
    assert([control becomeFirstResponder]);
    [control keyDown:[[PathControlTestEvent alloc]
        initWithType:NSEventTypeKeyDown keyCode:123]];
    [control keyDown:[[PathControlTestEvent alloc]
        initWithType:NSEventTypeKeyDown keyCode:36]];
    assert(control.clickedPathItem == middleItem);
    assert([control clickedPathComponentCell] == middleCell);
    assert(probe.singleActions == 2);

    PathControlMenuProbe *keyboardMenu = [[PathControlMenuProbe alloc]
        initWithTitle:@"Keyboard path menu"];
    control.menu = keyboardMenu;
    control.pathStyle = NSPathStylePopUp;
    [control keyDown:[[PathControlTestEvent alloc]
        initWithType:NSEventTypeKeyDown keyCode:125]];
    assert(keyboardMenu.popupCount == 1);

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

    trackingControl.trackingWindowAvailable = YES;
    [trackingControl updateTrackingAreas];
    assert(trackingControl.trackingAddCount == 1);
    assert(trackingControl.lastTrackingRect.size.width == 240);
    [trackingControl setFrame:NSMakeRect(0, 0, 320, 24)];
    assert(trackingControl.trackingRemoveCount == 1);
    assert(trackingControl.trackingAddCount == 2);

    PathControlPasteboardProbe *pasteboard = [[PathControlPasteboardProbe alloc] init];
    pasteboard.availableType = @"public.folder";
    PathControlDraggingInfoProbe *drag = [[PathControlDraggingInfoProbe alloc] init];
    drag.draggingPasteboard = pasteboard;
    drag.draggingLocation = NSMakePoint(12, 12);
    drag.draggingSourceOperationMask = 17;
    assert([control draggingSourceOperationMaskForLocal:YES] == 3);
    assert([control draggingSourceOperationMaskForLocal:NO] == 1);
    [control setDraggingSourceOperationMask:5 forLocal:YES];
    [control setDraggingSourceOperationMask:2 forLocal:NO];
    assert([control draggingSourceOperationMaskForLocal:YES] == 5);
    assert([control draggingSourceOperationMaskForLocal:NO] == 2);
    [control setDraggingSourceOperationMask:3 forLocal:YES];
    [control setDraggingSourceOperationMask:1 forLocal:NO];
    assert([control draggingEntered:drag] == 1);
    assert([control draggingUpdated:drag] == 1);
    pasteboard.availableType = @"public.file-url";
    pasteboard.string = @"file:///tmp/dropped-item";
    assert([control performDragOperation:drag]);
    assert([control.URL isEqual:[NSURL URLWithString:@"file:///tmp/dropped-item"]]);
    assert([[[control.pathItems objectAtIndex:control.pathItems.count - 1] title]
        isEqualToString:@"dropped-item"]);
    control.allowedTypes = nil;
    pasteboard.availableType = @"NSFilenamesPboardType";
    pasteboard.propertyList = @[@"/tmp/from-filenames"];
    assert([control performDragOperation:drag]);
    assert([control.URL isEqual:[NSURL fileURLWithPath:@"/tmp/from-filenames"]]);
    NSURL *lastDroppedURL = control.URL;
    pasteboard.availableType = @"public.file-url";
    pasteboard.propertyList = @[@"not-a-url-object"];
    pasteboard.string = nil;
    assert(![control performDragOperation:drag]);
    assert([control.URL isEqual:lastDroppedURL]);
    drag.draggingLocation = NSMakePoint(230, 12);
    assert([control draggingUpdated:drag] == 1);
    pasteboard.availableType = @"public.unknown";
    assert([control draggingUpdated:drag] == 0);
    assert([control draggingEntered:nil] == 0);
    [control draggingExited:drag];

    control.enabled = NO;
    pasteboard.string = @"file:///tmp/disabled-drop";
    assert(![control performDragOperation:drag]);
    assert([control.URL isEqual:lastDroppedURL]);
    [control mouseDown:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    [control mouseUp:[[PathControlTestEvent alloc]
        initWithLocation:NSMakePoint(12, 12) clickCount:1]];
    assert(probe.singleActions == 1);

    return 0;
}
