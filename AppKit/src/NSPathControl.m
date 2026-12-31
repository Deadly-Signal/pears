// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSURL.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#include "window/ws_window_backend.h"
#import <math.h>

typedef NSInteger PearsTrackingRectTag;

@interface NSView (PearsPathControlTracking)
- (PearsTrackingRectTag)addTrackingRect:(NSRect)rect owner:(id)owner
                               userData:(void *)userData assumeInside:(BOOL)assumeInside;
- (void)removeTrackingRect:(PearsTrackingRectTag)tag;
- (void)viewDidMoveToWindow;
- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view;
@end

@interface NSWindow (PearsPathTrackingIdentifier)
- (uint32_t)pearsWindowServerIdentifier;
@end

@interface PearsNSPathTrackingWindowRef : NSObject
@property (nonatomic, weak) NSWindow *window;
@end
@implementation PearsNSPathTrackingWindowRef
@end

@protocol PearsPathDraggingInfo <NSObject>
- (NSPasteboard *)draggingPasteboard;
- (NSPoint)draggingLocation;
- (unsigned long long)draggingSourceOperationMask;
@end

@interface NSPasteboard (PearsPathDropReading)
- (id)propertyListForType:(NSString *)type;
- (NSString *)stringForType:(NSString *)type;
@end

enum {
    PearsDragOperationNone = 0,
    PearsDragOperationCopy = 1,
    PearsDragOperationLink = 2,
    PearsDragOperationGeneric = 4,
    PearsDragOperationMove = 16
};

static NSArray<NSString *> *NSPathAcceptedPasteboardTypes(NSPathControl *control)
{
    NSArray *configured = control.allowedTypes;
    if (configured.count > 0)
        return configured;
    return @[@"public.file-url", @"NSFilenamesPboardType"];
}

static NSUInteger NSPathItemIndexAtPoint(NSPathControl *control, NSPoint point,
                                         CTFontRef font);

static NSUInteger NSPathDraggedItemIndex(NSPathControl *control, id info)
{
    if (info == nil || ![info respondsToSelector:@selector(draggingLocation)])
        return NSNotFound;
    NSPoint point = [control convertPoint:[(id<PearsPathDraggingInfo>)info draggingLocation]
                                fromView:nil];
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return NSNotFound;
    NSUInteger index = NSPathItemIndexAtPoint(control, point, font);
    CFRelease(font);
    return index;
}

static char PearsPathControlItemStateKey;

@interface PearsPathControlItemState : NSObject
@property (nonatomic, copy) NSURL *URL;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, strong) NSImage *image;
@end

@implementation PearsPathControlItemState
@end

static PearsPathControlItemState *PearsPathItemState(NSPathControlItem *item,
                                                      BOOL create)
{
    @synchronized (item) {
        PearsPathControlItemState *state = objc_getAssociatedObject(
            item, &PearsPathControlItemStateKey);
        if (state == nil && create) {
            state = [[PearsPathControlItemState alloc] init];
            objc_setAssociatedObject(item, &PearsPathControlItemStateKey, state,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return state;
    }
}

@implementation NSPathControlItem
- (NSURL *)URL { return PearsPathItemState(self, NO).URL; }
- (void)setURL:(NSURL *)value { PearsPathItemState(self, YES).URL = value; }
- (NSString *)title { return PearsPathItemState(self, NO).title; }
- (void)setTitle:(NSString *)value { PearsPathItemState(self, YES).title = value; }
- (NSAttributedString *)attributedTitle
{
    return PearsPathItemState(self, NO).attributedTitle;
}
- (void)setAttributedTitle:(NSAttributedString *)value
{
    PearsPathItemState(self, YES).attributedTitle = value;
}
- (NSImage *)image { return PearsPathItemState(self, NO).image; }
- (void)setImage:(NSImage *)value { PearsPathItemState(self, YES).image = value; }
- (NSPathComponentCell *)pathComponentCell { return _cell; }
+ (instancetype)itemWithCell:(NSPathComponentCell *)cell
{
    return [[self alloc] initWithPathComponentCell:cell];
}
- (instancetype)initWithPathComponentCell:(NSPathComponentCell *)cell
{
    self = [self init];
    if (self != nil) {
        _cell = cell;
        self.title = cell.stringValue;
        self.URL = cell.URL;
        self.image = cell.image;
    }
    return self;
}
@end

@interface NSPathControlAuxiliary : NSObject {
@public
    NSMutableDictionary *values;
}
@end

@implementation NSPathControlAuxiliary
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        values = [[NSMutableDictionary alloc] init];
    return self;
}
@end

@interface NSPathControl (NSPathControlStateAccess)
- (id)_pathAuxiliary;
- (id)clickedPathComponentCell;
@end

static id NSPathValue(NSPathControl *control, NSString *key)
{
    NSPathControlAuxiliary *aux = (NSPathControlAuxiliary *)[control _pathAuxiliary];
    return aux->values[key];
}

static void NSSetPathValue(NSPathControl *control, NSString *key, id value)
{
    NSPathControlAuxiliary *aux = (NSPathControlAuxiliary *)[control _pathAuxiliary];
    if (value != nil)
        aux->values[key] = value;
    else
        [aux->values removeObjectForKey:key];
}

static CTLineRef NSPathCreateLine(NSString *title, CTFontRef font)
{
    if (title == nil)
        title = @"";
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:title attributes:attributes];
    return CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
}

static NSString *NSPathTitle(NSPathControlItem *item)
{
    NSAttributedString *attributed = item.attributedTitle;
    if (attributed.length > 0)
        return attributed.string;
    if (item.title.length > 0)
        return item.title;
    return item.URL.lastPathComponent ?: @"";
}

static double NSPathTitleWidth(NSString *title, CTFontRef font)
{
    CTLineRef line = NSPathCreateLine(title, font);
    if (line == NULL)
        return 0.0;
    double width = CTLineGetTypographicBounds(line, NULL, NULL, NULL);
    CFRelease(line);
    return isfinite(width) && width > 0.0 ? width : 0.0;
}

static NSSize NSPathItemImageSlotSize(NSPathControlItem *item)
{
    NSImage *image = item.image;
    NSSize size = image.size;
    if (!isfinite(size.width) || size.width <= 0.0 ||
        !isfinite(size.height) || size.height <= 0.0)
        return NSZeroSize;
    double scale = fmin(16.0 / size.width, 16.0 / size.height);
    return NSMakeSize(size.width * scale, size.height * scale);
}

static NSArray<NSNumber *> *NSPathComponentWidths(NSArray *items, CTFontRef font,
                                                   double availableWidth)
{
    NSMutableArray<NSNumber *> *widths = [[NSMutableArray alloc] init];
    double total = 0.0;
    for (NSPathControlItem *item in items) {
        NSSize iconSize = NSPathItemImageSlotSize(item);
        double iconAllowance = iconSize.width > 0.0 ? iconSize.width + 5.0 : 0.0;
        double width = fmax(28.0,
            NSPathTitleWidth(NSPathTitle(item), font) + 20.0 + iconAllowance);
        [widths addObject:@(width)];
        total += width;
    }
    double separatorWidth = items.count > 1 ? (double)(items.count - 1) * 15.0 : 0.0;
    double budget = fmax(0.0, availableWidth - separatorWidth);
    if (total > budget && total > 0.0) {
        double scale = budget / total;
        for (NSUInteger index = 0; index < widths.count; index++)
            widths[index] = @([widths[index] doubleValue] * scale);
    }
    return widths;
}

static NSUInteger NSPathItemIndexAtPoint(NSPathControl *control, NSPoint point,
                                         CTFontRef font)
{
    NSArray *items = control.pathItems;
    if (items.count == 0 || !NSPointInRect(point, control.bounds))
        return NSNotFound;
    double inset = control.pathStyle == NSPathStylePopUp ? 8.0 : 4.0;
    NSArray<NSNumber *> *widths = NSPathComponentWidths(
        items, font, fmax(0.0, control.bounds.size.width - inset * 2.0));
    double x = control.bounds.origin.x + inset;
    for (NSUInteger index = 0; index < items.count; index++) {
        double width = [widths[index] doubleValue];
        if (point.x >= x && point.x < x + width)
            return index;
        x += width + 15.0;
    }
    return NSNotFound;
}

static NSUInteger NSPathItemIndexForEvent(NSPathControl *control, NSEvent *event)
{
    if (event == nil)
        return NSNotFound;
    NSPoint point = [control convertPoint:event.locationInWindow fromView:nil];
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return NSNotFound;
    NSUInteger index = NSPathItemIndexAtPoint(control, point, font);
    CFRelease(font);
    return index;
}

static NSInteger NSPathSelectedItemIndex(NSPathControl *control)
{
    NSPathControlItem *selected = NSPathValue(control, @"selectedPathItem");
    return selected == nil ? -1 :
        (NSInteger)[control.pathItems indexOfObjectIdenticalTo:selected];
}

static void NSPathSelectItemAtIndex(NSPathControl *control, NSInteger index)
{
    NSArray *items = control.pathItems;
    NSPathControlItem *item = index >= 0 && (NSUInteger)index < items.count ?
        items[(NSUInteger)index] : nil;
    if (NSPathValue(control, @"selectedPathItem") == item)
        return;
    NSSetPathValue(control, @"selectedPathItem", item);
    [control setNeedsDisplay:YES];
}

static NSPoint NSPathItemCenter(NSPathControl *control, NSUInteger index)
{
    NSArray *items = control.pathItems;
    if (index >= items.count)
        return NSMakePoint(NSMidX(control.bounds), NSMidY(control.bounds));
    double inset = control.pathStyle == NSPathStylePopUp ? 8.0 : 4.0;
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return NSMakePoint(NSMidX(control.bounds), NSMidY(control.bounds));
    NSArray<NSNumber *> *widths = NSPathComponentWidths(
        items, font, fmax(0.0, control.bounds.size.width - inset * 2.0));
    CFRelease(font);
    double x = control.bounds.origin.x + inset;
    for (NSUInteger current = 0; current < index; current++)
        x += [widths[current] doubleValue] + 15.0;
    x += [widths[index] doubleValue] * 0.5;
    return NSMakePoint(x, NSMidY(control.bounds));
}

static void NSPathActivateItem(NSPathControl *control, NSUInteger index,
                               NSPoint anchor, NSInteger clickCount)
{
    NSArray *items = control.pathItems;
    if (!control.isEnabled || index >= items.count)
        return;
    NSPathControlItem *item = items[index];
    NSArray *cells = control.pathComponentCells;
    id cell = index < cells.count ? cells[index] : nil;
    NSPathSelectItemAtIndex(control, (NSInteger)index);
    NSSetPathValue(control, @"clickedPathItem", item);
    NSSetPathValue(control, @"clickedPathComponentCell", cell);

    NSMenu *menu = control.menu;
    if (control.pathStyle == NSPathStylePopUp && menu != nil) {
        [control pathCell:cell willPopUpMenu:menu];
        if ([menu popUpMenuPositioningItem:nil atLocation:anchor inView:control])
            return;
    }

    SEL action = control.action;
    SEL doubleAction = control.doubleAction;
    if (doubleAction != NULL && clickCount > 1)
        action = doubleAction;
    if (action != NULL)
        (void)[control sendAction:action to:control.target];
}

static void NSPathUpdateHoveredItem(NSPathControl *control, NSUInteger index)
{
    NSNumber *previous = NSPathValue(control, @"hoveredPathItemIndex");
    if (previous.unsignedIntegerValue == index &&
        (previous != nil || index == NSNotFound))
        return;
    NSSetPathValue(control, @"hoveredPathItemIndex",
                   index == NSNotFound ? nil : @(index));
    [control setNeedsDisplay:YES];
}

@implementation NSPathControl

- (id)_pathAuxiliary { return _pathAux; }
- (id)clickedPathComponentCell
{
    return NSPathValue(self, @"clickedPathComponentCell");
}

- (BOOL)becomeFirstResponder
{
    BOOL becameFirstResponder = [super becomeFirstResponder];
    if (becameFirstResponder && NSPathSelectedItemIndex(self) < 0 &&
        self.pathItems.count > 0)
        NSPathSelectItemAtIndex(self, (NSInteger)self.pathItems.count - 1);
    return becameFirstResponder;
}

- (BOOL)acceptsFirstResponder
{
    return self.isEnabled && self.pathItems.count > 0;
}

- (void)keyDown:(NSEvent *)event
{
    if (event.type != NSEventTypeKeyDown || !self.isEnabled ||
        self.pathItems.count == 0 ||
        (event.modifierFlags & (NSEventModifierFlagCommand |
                                NSEventModifierFlagOption |
                                NSEventModifierFlagControl)) != 0) {
        [super keyDown:event];
        return;
    }

    NSInteger selectedIndex = NSPathSelectedItemIndex(self);
    NSInteger lastIndex = (NSInteger)self.pathItems.count - 1;
    switch (event.keyCode) {
    case 123: // Left
        NSPathSelectItemAtIndex(self, selectedIndex < 0 ? lastIndex :
            (selectedIndex > 0 ? selectedIndex - 1 : 0));
        return;
    case 124: // Right
        NSPathSelectItemAtIndex(self, selectedIndex < 0 ? 0 :
            (selectedIndex < lastIndex ? selectedIndex + 1 : lastIndex));
        return;
    case 125: // Down opens the selected component's menu.
        if (self.pathStyle == NSPathStylePopUp && self.menu != nil) {
            NSUInteger index = selectedIndex < 0 ? (NSUInteger)lastIndex :
                (NSUInteger)selectedIndex;
            NSPathActivateItem(self, index, NSPathItemCenter(self, index), 1);
            return;
        }
        break;
    case 36: // Return
    case 49: // Space
        if (selectedIndex < 0)
            selectedIndex = lastIndex;
        NSPathActivateItem(self, (NSUInteger)selectedIndex,
                           NSPathItemCenter(self, (NSUInteger)selectedIndex), 1);
        return;
    default:
        break;
    }
    [super keyDown:event];
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _pathAux = [[NSPathControlAuxiliary alloc] init];
        _draggingSourceOperationMaskForLocal = PearsDragOperationCopy | PearsDragOperationLink;
        _draggingSourceOperationMaskForNonLocal = PearsDragOperationCopy;
        NSSetPathValue(self, @"editable", @NO);
        NSSetPathValue(self, @"pathStyle", @0);
        NSSetPathValue(self, @"pathItems", @[]);
        NSSetPathValue(self, @"pathComponentCells", @[]);
    }
    return self;
}

- (void)dealloc
{
    [self _removeTrackingRects];
}

- (void)_removeTrackingRects
{
    NSNumber *trackingTag = NSPathValue(self, @"pathTrackingRectTag");
    PearsNSPathTrackingWindowRef *windowReference =
        NSPathValue(self, @"pathTrackingWindowReference");
    NSWindow *registeredWindow = windowReference.window;
    if (trackingTag.integerValue > 0 && registeredWindow != nil &&
        [registeredWindow respondsToSelector:
            @selector(pearsWindowServerIdentifier)]) {
        uint32_t windowIdentifier =
            [registeredWindow pearsWindowServerIdentifier];
        if (windowIdentifier != 0)
            (void)pears_ws_tracking_remove(windowIdentifier,
                (uint64_t)trackingTag.unsignedLongLongValue);
    }
    if (trackingTag != nil &&
        [self respondsToSelector:@selector(removeTrackingRect:)])
        [self removeTrackingRect:(PearsTrackingRectTag)trackingTag.integerValue];
    NSSetPathValue(self, @"pathTrackingRectTag", nil);
    NSSetPathValue(self, @"pathTrackingRectBounds", nil);
    NSSetPathValue(self, @"pathTrackingWindowPointer", nil);
    NSSetPathValue(self, @"pathTrackingWindowReference", nil);
    NSSetPathValue(self, @"hoveredPathItemIndex", nil);
}

- (void)updateTrackingAreas
{
    NSRect bounds = self.bounds;
    NSWindow *window = self.window;
    NSValue *previousBounds = NSPathValue(self, @"pathTrackingRectBounds");
    NSValue *previousWindowPointer = NSPathValue(self, @"pathTrackingWindowPointer");
    if (previousBounds != nil && NSEqualRects(previousBounds.rectValue, bounds) &&
        NSPathValue(self, @"pathTrackingRectTag") != nil &&
        previousWindowPointer.pointerValue == (__bridge const void *)window)
        return;

    [self _removeTrackingRects];
    NSSetPathValue(self, @"pathTrackingRectBounds", [NSValue valueWithRect:bounds]);
    if (window != nil)
        NSSetPathValue(self, @"pathTrackingWindowPointer",
                       [NSValue valueWithPointer:(__bridge const void *)window]);
    if (window != nil) {
        PearsNSPathTrackingWindowRef *windowReference =
            [[PearsNSPathTrackingWindowRef alloc] init];
        windowReference.window = window;
        NSSetPathValue(self, @"pathTrackingWindowReference", windowReference);
    }
    if (window == nil ||
        ![self respondsToSelector:@selector(addTrackingRect:owner:userData:assumeInside:)])
        return;
    PearsTrackingRectTag tag = [self addTrackingRect:bounds owner:self
        userData:NULL assumeInside:NO];
    NSSetPathValue(self, @"pathTrackingRectTag", @(tag));
    if (tag > 0 && [window respondsToSelector:
            @selector(pearsWindowServerIdentifier)]) {
        uint32_t windowIdentifier = [window pearsWindowServerIdentifier];
        NSRect windowRect = [self convertRect:bounds toView:nil];
        PearsWindowRect trackingRect = {
            .x = windowRect.origin.x,
            .y = window.frame.size.height - NSMaxY(windowRect),
            .width = windowRect.size.width,
            .height = windowRect.size.height
        };
        // The local NSView tracker remains the fallback for fractional
        // coordinates or when the server connection cannot accept this region.
        (void)pears_ws_tracking_set(windowIdentifier, (uint64_t)tag,
                                    trackingRect);
    }
    [self setNeedsDisplay:YES];
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    [self updateTrackingAreas];
}

- (void)setFrame:(NSRect)frame
{
    [super setFrame:frame];
    if (_pathAux != nil)
        [self updateTrackingAreas];
}

- (void)setBounds:(NSRect)bounds
{
    [super setBounds:bounds];
    if (_pathAux != nil)
        [self updateTrackingAreas];
}

- (BOOL)isEditable { return [NSPathValue(self, @"editable") boolValue]; }
- (void)setEditable:(BOOL)value
{
    NSSetPathValue(self, @"editable", @(value));
    [self setNeedsDisplay:YES];
}
- (NSArray *)allowedTypes { return NSPathValue(self, @"allowedTypes"); }
- (void)setAllowedTypes:(NSArray *)value
{
    NSSetPathValue(self, @"allowedTypes", [value copy]);
}
- (NSString *)placeholderString { return NSPathValue(self, @"placeholderString"); }
- (void)setPlaceholderString:(NSString *)value
{
    NSSetPathValue(self, @"placeholderString", [value copy]);
    [self setNeedsDisplay:YES];
}
- (NSAttributedString *)placeholderAttributedString { return NSPathValue(self, @"placeholderAttributedString"); }
- (void)setPlaceholderAttributedString:(NSAttributedString *)value
{
    NSSetPathValue(self, @"placeholderAttributedString", [value copy]);
    [self setNeedsDisplay:YES];
}
- (NSURL *)URL { return NSPathValue(self, @"URL"); }
- (void)setURL:(NSURL *)value
{
    NSURL *URL = [value copy];
    NSSetPathValue(self, @"URL", URL);
    NSMutableArray *items = [[NSMutableArray alloc] init];
    // File URLs use standardized absolute paths so trailing separators and
    // dot components cannot create duplicate or misleading path items.
    NSURL *cursor = URL.isFileURL ? (URL.standardizedURL ?: URL) : URL;
    while (cursor != nil) {
        NSString *component = [cursor lastPathComponent];
        NSPathControlItem *item = [[NSPathControlItem alloc] init];
        item.URL = cursor;
        item.title = component.length > 0 ? component :
            (cursor.isFileURL ? (cursor.path ?: cursor.absoluteString) :
                                (cursor.absoluteString ?: @""));
        [items insertObject:item atIndex:0];
        if (!cursor.isFileURL)
            break;
        NSURL *parent = [cursor URLByDeletingLastPathComponent];
        if (parent == nil || [parent isEqual:cursor] ||
            parent.path.length >= cursor.path.length)
            break;
        cursor = parent;
    }
    NSSetPathValue(self, @"pathItems", [items copy]);
    // Cells belong to the previous item sequence and must not remain indexed
    // against newly-created components.
    NSSetPathValue(self, @"pathComponentCells", @[]);
    NSSetPathValue(self, @"selectedPathItem", items.lastObject);
    [self setNeedsDisplay:YES];
}
- (SEL)doubleAction { return (SEL)[NSPathValue(self, @"doubleAction") pointerValue]; }
- (void)setDoubleAction:(SEL)value { NSSetPathValue(self, @"doubleAction", [NSValue valueWithPointer:value]); }
- (NSPathStyle)pathStyle { return (NSPathStyle)[NSPathValue(self, @"pathStyle") longLongValue]; }
- (void)setPathStyle:(NSPathStyle)value
{
    NSPathStyle style = value < NSPathStyleStandard || value > NSPathStylePopUp ?
        NSPathStyleStandard : value;
    NSSetPathValue(self, @"pathStyle", @(style));
    [self setNeedsDisplay:YES];
}
- (NSPathControlItem *)clickedPathItem { return NSPathValue(self, @"clickedPathItem"); }
- (NSArray *)pathItems { return NSPathValue(self, @"pathItems"); }
- (void)setPathItems:(NSArray *)value
{
    NSMutableArray *validatedItems = [[NSMutableArray alloc] init];
    for (id item in value ?: @[]) {
        if ([item isKindOfClass:[NSPathControlItem class]])
            [validatedItems addObject:item];
    }
    NSArray *items = [validatedItems copy];
    NSSetPathValue(self, @"pathItems", items);
    NSArray *cells = NSPathValue(self, @"pathComponentCells");
    if (cells.count != items.count) {
        // Cells are positional; preserve only the prefix that still maps to
        // the same path-item indices and leave new components cell-less.
        NSUInteger retainedCount = MIN(cells.count, items.count);
        NSSetPathValue(self, @"pathComponentCells",
            retainedCount == 0 ? @[] :
                [cells subarrayWithRange:NSMakeRange(0, retainedCount)]);
    }
    NSPathControlItem *clicked = NSPathValue(self, @"clickedPathItem");
    if (clicked != nil && [items indexOfObjectIdenticalTo:clicked] == NSNotFound) {
        NSSetPathValue(self, @"clickedPathItem", nil);
        NSSetPathValue(self, @"clickedPathComponentCell", nil);
    }
    NSPathControlItem *pressed = NSPathValue(self, @"pressedPathItem");
    if (pressed != nil && [items indexOfObjectIdenticalTo:pressed] == NSNotFound) {
        NSSetPathValue(self, @"pressedPathItem", nil);
        NSSetPathValue(self, @"pressedPathClickCount", nil);
        NSSetPathValue(self, @"pressedPathInside", nil);
    }
    NSPathControlItem *selected = NSPathValue(self, @"selectedPathItem");
    if (selected != nil && [items indexOfObjectIdenticalTo:selected] == NSNotFound)
        NSSetPathValue(self, @"selectedPathItem", nil);
    NSURL *lastURL = nil;
    if ([items count] > 0) {
        id lastItem = [items objectAtIndex:[items count] - 1];
        if ([lastItem respondsToSelector:@selector(URL)])
            lastURL = [lastItem URL];
    }
    NSSetPathValue(self, @"URL", [lastURL copy]);
    NSSetPathValue(self, @"selectedPathItem",
                   selected != nil && [items indexOfObjectIdenticalTo:selected] != NSNotFound ?
                       selected : items.lastObject);
    [self setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor { return NSPathValue(self, @"backgroundColor"); }
- (void)setBackgroundColor:(NSColor *)value
{
    NSSetPathValue(self, @"backgroundColor", [value copy]);
    [self setNeedsDisplay:YES];
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSMenu *)menu { return NSPathValue(self, @"menu"); }
- (void)setMenu:(NSMenu *)value { NSSetPathValue(self, @"menu", value); }
- (NSArray *)pathComponentCells { return NSPathValue(self, @"pathComponentCells"); }
- (void)setPathComponentCells:(NSArray *)value
{
    NSSetPathValue(self, @"pathComponentCells", [value copy] ?: @[]);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;

    NSRect bounds = self.bounds;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(bounds.origin.x, bounds.origin.y,
                                            bounds.size.width, bounds.size.height));
    NSColor *background = self.backgroundColor ?: [NSColor controlBackgroundColor];
    [background setFill];
    NSRectFill(bounds);

    BOOL popup = self.pathStyle == NSPathStylePopUp;
    if (popup) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(bounds);
    }

    NSArray *items = self.pathItems;
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL) {
        CGContextRestoreGState(context);
        return;
    }
    NSString *placeholder = self.placeholderAttributedString.length > 0 ?
        self.placeholderAttributedString.string : self.placeholderString;
    if (items.count == 0 && placeholder.length > 0) {
        CTLineRef line = NSPathCreateLine(placeholder, font);
        if (line != NULL) {
            CGContextSetTextPosition(context, bounds.origin.x + 7.0,
                bounds.origin.y + (bounds.size.height - 13.0) * 0.5);
            [[NSColor grayColor] set];
            CTLineDraw(line, context);
            CFRelease(line);
        }
        CGContextRestoreGState(context);
        CFRelease(font);
        return;
    }

    double inset = popup ? 8.0 : 4.0;
    NSArray<NSNumber *> *widths = NSPathComponentWidths(
        items, font, fmax(0.0, bounds.size.width - inset * 2.0));
    double x = bounds.origin.x + inset;
    double baseline = bounds.origin.y + (bounds.size.height - 13.0) * 0.5;
    NSNumber *hoveredItemIndex = NSPathValue(self, @"hoveredPathItemIndex");
    for (NSUInteger index = 0; index < items.count; index++) {
        NSPathControlItem *item = items[index];
        id<NSPathControlDelegate> delegate = self.delegate;
        SEL displaySelector = @selector(pathControl:willDisplayPathItem:);
        if ([delegate respondsToSelector:displaySelector])
            [delegate pathControl:self willDisplayPathItem:item];
        double width = [widths[index] doubleValue];
        BOOL hovered = hoveredItemIndex != nil &&
                       hoveredItemIndex.unsignedIntegerValue == index;
        BOOL selected = NSPathValue(self, @"selectedPathItem") == item;
        if (self.pathStyle == NSPathStyleNavigationBar || hovered || selected) {
            NSColor *fill = index + 1 == items.count ?
                [NSColor colorWithCalibratedWhite:0.90 alpha:1.0] :
                [NSColor colorWithCalibratedWhite:0.96 alpha:1.0];
            if (hovered || selected)
                fill = [NSColor selectedControlColor];
            [fill setFill];
            NSRectFill(NSMakeRect(x, bounds.origin.y, width, bounds.size.height));
        }
        CTLineRef line = item.attributedTitle.length > 0 ?
            CTLineCreateWithAttributedString(
                (__bridge CFAttributedStringRef)item.attributedTitle) :
            NSPathCreateLine(NSPathTitle(item), font);
        if (line != NULL) {
            double textWidth = CTLineGetTypographicBounds(line, NULL, NULL, NULL);
            NSSize iconSize = NSPathItemImageSlotSize(item);
            NSImage *image = item.image;
            BOOL drawsImage = image != nil && iconSize.width > 0.0 &&
                width >= iconSize.width + 12.0;
            double contentLeft = x + (drawsImage ? iconSize.width + 9.0 : 4.0);
            double contentWidth = fmax(0.0, width - (contentLeft - x) - 4.0);
            double textX = contentLeft + fmax(0.0, (contentWidth - textWidth) * 0.5);
            if (drawsImage) {
                NSRect imageFrame = NSMakeRect(x + 4.0,
                    bounds.origin.y + (bounds.size.height - iconSize.height) * 0.5,
                    iconSize.width, iconSize.height);
                [image drawInRect:imageFrame fromRect:NSZeroRect
                       operation:NSCompositeSourceOver fraction:1.0];
            }
            CGContextSetTextPosition(context, textX, baseline);
            NSColor *textColor = !self.isEnabled ? [NSColor disabledControlTextColor] :
                ((hovered || selected) ? [NSColor selectedControlTextColor] :
                                         [NSColor controlTextColor]);
            [textColor set];
            CTLineDraw(line, context);
            CFRelease(line);
        }
        x += width;
        if (index + 1 < items.count) {
            [[NSColor grayColor] set];
            CGContextBeginPath(context);
            CGContextMoveToPoint(context, x + 4.0, bounds.origin.y + bounds.size.height * 0.32);
            CGContextAddLineToPoint(context, x + 8.0, bounds.origin.y + bounds.size.height * 0.5);
            CGContextAddLineToPoint(context, x + 4.0, bounds.origin.y + bounds.size.height * 0.68);
            CGContextStrokePath(context);
            x += 15.0;
        }
    }
    CGContextRestoreGState(context);
    CFRelease(font);
}

- (void)mouseDown:(id)event
{
    if (!self.isEnabled || event == nil) {
        NSSetPathValue(self, @"pressedPathItem", nil);
        return;
    }
    NSUInteger index = NSPathItemIndexForEvent(self, event);
    if (index == NSNotFound || index >= self.pathItems.count) {
        NSSetPathValue(self, @"pressedPathItem", nil);
        return;
    }

    NSPathControlItem *item = self.pathItems[index];
    NSSetPathValue(self, @"pressedPathItem", item);
    NSPathSelectItemAtIndex(self, (NSInteger)index);
    NSSetPathValue(self, @"pressedPathClickCount", @([event clickCount]));
    NSSetPathValue(self, @"pressedPathInside", @YES);
    NSPathUpdateHoveredItem(self, index);
    [self setNeedsDisplay:YES];
}

- (void)mouseDragged:(NSEvent *)event
{
    NSPathControlItem *pressedItem = NSPathValue(self, @"pressedPathItem");
    NSUInteger index = NSPathItemIndexForEvent(self, event);
    NSUInteger pressedIndex = pressedItem == nil ? NSNotFound :
        [self.pathItems indexOfObjectIdenticalTo:pressedItem];
    NSPathUpdateHoveredItem(self, index);
    BOOL pressedInside = pressedItem != nil && index != NSNotFound &&
                         index == pressedIndex;
    if (pressedInside != [NSPathValue(self, @"pressedPathInside") boolValue]) {
        NSSetPathValue(self, @"pressedPathInside", @(pressedInside));
        [self setNeedsDisplay:YES];
    }
}

- (void)mouseUp:(NSEvent *)event
{
    NSPathControlItem *pressedItem = NSPathValue(self, @"pressedPathItem");
    NSNumber *clickCount = NSPathValue(self, @"pressedPathClickCount");
    NSUInteger pressedIndex = pressedItem == nil ? NSNotFound :
        [self.pathItems indexOfObjectIdenticalTo:pressedItem];
    NSUInteger releasedIndex = NSPathItemIndexForEvent(self, event);
    BOOL shouldActivate = self.isEnabled && pressedItem != nil &&
        pressedIndex != NSNotFound && releasedIndex == pressedIndex;
    NSSetPathValue(self, @"pressedPathItem", nil);
    NSSetPathValue(self, @"pressedPathClickCount", nil);
    NSSetPathValue(self, @"pressedPathInside", nil);
    NSPathUpdateHoveredItem(self, releasedIndex);
    [self setNeedsDisplay:YES];
    if (!shouldActivate)
        return;

    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSPathActivateItem(self, pressedIndex, point, clickCount.integerValue);
}

- (void)mouseEntered:(NSEvent *)event
{
    NSPathUpdateHoveredItem(self, NSPathItemIndexForEvent(self, event));
}

- (void)mouseExited:(NSEvent *)event
{
    (void)event;
    NSPathUpdateHoveredItem(self, NSNotFound);
}

- (unsigned long long)draggingSourceOperationMaskForLocal:(BOOL)local
{
    return local ? _draggingSourceOperationMaskForLocal :
                   _draggingSourceOperationMaskForNonLocal;
}

- (void)setDraggingSourceOperationMask:(unsigned long long)mask forLocal:(BOOL)local
{
    if (local)
        _draggingSourceOperationMaskForLocal = mask;
    else
        _draggingSourceOperationMaskForNonLocal = mask;
}

- (unsigned long long)draggingEntered:(id)draggingInfo
{
    if (draggingInfo == nil ||
        ![draggingInfo respondsToSelector:@selector(draggingPasteboard)])
        return PearsDragOperationNone;
    NSPasteboard *pasteboard = [(id<PearsPathDraggingInfo>)draggingInfo draggingPasteboard];
    NSArray *acceptedTypes = NSPathAcceptedPasteboardTypes(self);
    if (pasteboard == nil || [pasteboard availableTypeFromArray:acceptedTypes] == nil)
        return PearsDragOperationNone;

    unsigned long long sourceMask = PearsDragOperationCopy;
    if ([draggingInfo respondsToSelector:@selector(draggingSourceOperationMask)])
        sourceMask = [(id<PearsPathDraggingInfo>)draggingInfo draggingSourceOperationMask];
    unsigned long long operation = sourceMask & PearsDragOperationCopy;
    NSUInteger index = NSPathDraggedItemIndex(self, draggingInfo);
    NSSetPathValue(self, @"draggedPathItemIndex",
                   index == NSNotFound ? nil : @(index));
    NSPathUpdateHoveredItem(self, index);
    [self setNeedsDisplay:YES];
    return operation;
}

- (unsigned long long)draggingUpdated:(id)draggingInfo
{
    if (draggingInfo == nil ||
        ![draggingInfo respondsToSelector:@selector(draggingPasteboard)]) {
        [self draggingExited:draggingInfo];
        return PearsDragOperationNone;
    }
    NSPasteboard *pasteboard = [(id<PearsPathDraggingInfo>)draggingInfo draggingPasteboard];
    if (pasteboard == nil ||
        [pasteboard availableTypeFromArray:NSPathAcceptedPasteboardTypes(self)] == nil) {
        [self draggingExited:draggingInfo];
        return PearsDragOperationNone;
    }
    unsigned long long sourceMask = PearsDragOperationCopy;
    if ([draggingInfo respondsToSelector:@selector(draggingSourceOperationMask)])
        sourceMask = [(id<PearsPathDraggingInfo>)draggingInfo draggingSourceOperationMask];
    NSUInteger index = NSPathDraggedItemIndex(self, draggingInfo);
    NSSetPathValue(self, @"draggedPathItemIndex",
                   index == NSNotFound ? nil : @(index));
    NSPathUpdateHoveredItem(self, index);
    return sourceMask & PearsDragOperationCopy;
}

- (void)draggingExited:(id)draggingInfo
{
    (void)draggingInfo;
    NSSetPathValue(self, @"draggedPathItemIndex", nil);
    NSPathUpdateHoveredItem(self, NSNotFound);
}

- (BOOL)performDragOperation:(id)draggingInfo
{
    if (!self.isEnabled || draggingInfo == nil ||
        ![draggingInfo respondsToSelector:@selector(draggingPasteboard)])
        return NO;

    NSPasteboard *pasteboard =
        [(id<PearsPathDraggingInfo>)draggingInfo draggingPasteboard];
    NSString *type = [pasteboard
        availableTypeFromArray:NSPathAcceptedPasteboardTypes(self)];
    if (type == nil)
        return NO;

    NSURL *droppedURL = nil;
    id value = [pasteboard propertyListForType:type];
    if ([value isKindOfClass:[NSURL class]]) {
        droppedURL = value;
    } else if ([value isKindOfClass:[NSString class]]) {
        NSString *string = value;
        droppedURL = [type isEqualToString:@"NSFilenamesPboardType"] ?
            [NSURL fileURLWithPath:string] : [NSURL URLWithString:string];
    } else if ([value isKindOfClass:[NSArray class]] &&
               [type isEqualToString:@"NSFilenamesPboardType"] &&
               [value count] > 0 && [[value objectAtIndex:0]
                   isKindOfClass:[NSString class]]) {
        droppedURL = [NSURL fileURLWithPath:[value objectAtIndex:0]];
    }
    if (droppedURL == nil && [type isEqualToString:@"public.file-url"]) {
        NSString *string = [pasteboard stringForType:type];
        if (string.length > 0)
            droppedURL = [NSURL URLWithString:string];
    }
    if (droppedURL == nil)
        return NO;

    self.URL = droppedURL;
    [self draggingExited:draggingInfo];
    return YES;
}

- (void)pathCell:(id)cell willPopUpMenu:(NSMenu *)menu
{
    (void)cell;
    id<NSPathControlDelegate> delegate = self.delegate;
    SEL selector = @selector(pathControl:willPopUpMenu:);
    if ([delegate respondsToSelector:selector])
        [delegate pathControl:self willPopUpMenu:menu];
}

@end
