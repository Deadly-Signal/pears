// SPDX-License-Identifier: MIT
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <Carbon/Carbon.h>
#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSString (PearsNativeMenuDrawing)
- (NSSize)sizeWithAttributes:(NSDictionary *)attributes;
- (void)drawAtPoint:(NSPoint)point withAttributes:(NSDictionary *)attributes;
@end

extern char PopupTrackingOwnerKey;
char PearsPopupSelectionHandlerKey;

@interface NSMenuItem (PearsMenuMembership)
- (BOOL)pearsCanJoinMenu:(NSMenu *)menu;
@end

@interface PearsNSMenuState : NSObject
@property (nonatomic, weak) id<NSMenuDelegate> delegate;
@property (nonatomic) signed char autoenablesItems;
@property (nonatomic, weak) NSMenuItem *highlightedItem;
@property (nonatomic) BOOL tracking;
@property (nonatomic) NSPoint trackingLocation;
@property (nonatomic, strong) NSWindow *trackingWindow;
@property (nonatomic, weak) NSWindow *previousKeyWindow;
@property (nonatomic, weak) id trackingView;
@property (nonatomic, strong) NSTimer *submenuTimer;
@property (nonatomic, strong) NSTimer *pointerExitTimer;
@property (nonatomic, weak) NSMenuItem *pendingSubmenuItem;
@property (nonatomic, weak) NSMenuItem *pressedItem;
@property (nonatomic, weak) id popupOwner;
@property (nonatomic, copy) NSString *typeAheadPrefix;
@property (nonatomic, strong) NSTimer *typeAheadTimer;
@property (nonatomic) NSUInteger keyEquivalentSearchDepth;
@property (nonatomic) NSUInteger updateRecursionDepth;
@property (nonatomic) double minimumWidth;
@end

@implementation PearsNSMenuState
@end

static char PearsNSMenuStateAssociationKey;
static char PearsNSMenuWindowEntryKey;
static PearsNSMenuState *pears_menu_state(NSMenu *menu, BOOL create);
static void pears_menu_refresh_tracking_rows(NSMenu *menu);

static void pears_menu_update_windows(NSMenu *menu, id application)
{
    SEL windowsSelector = @selector(orderedWindows);
    if (![application respondsToSelector:windowsSelector])
        return;
    NSArray *windows = ((id (*)(id, SEL))objc_msgSend)(application,
                                                       windowsSelector);
    if (![windows isKindOfClass:[NSArray class]])
        return;

    NSArray *oldItems = [menu.itemArray copy];
    for (NSMenuItem *item in oldItems) {
        if (objc_getAssociatedObject(item, &PearsNSMenuWindowEntryKey) != nil)
            [menu removeItem:item];
    }
    for (id window in windows) {
        if (![window respondsToSelector:@selector(title)] ||
            ![window respondsToSelector:@selector(makeKeyAndOrderFront:)])
            continue;
        NSString *title = ((id (*)(id, SEL))objc_msgSend)(
            window, @selector(title));
        if (![title isKindOfClass:[NSString class]] || title.length == 0)
            title = @"Untitled";
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
            action:@selector(makeKeyAndOrderFront:) keyEquivalent:@""];
        item.target = window;
        item.representedObject = window;
        objc_setAssociatedObject(item, &PearsNSMenuWindowEntryKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [menu addItem:item];
    }
}

static void pears_menu_reset_type_ahead(NSMenu *menu)
{
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    if (state == nil)
        return;
    [state.typeAheadTimer invalidate];
    state.typeAheadTimer = nil;
    state.typeAheadPrefix = @"";
}

static BOOL pears_menu_has_tracking_submenu(NSMenu *menu)
{
    NSMenuItem *item = pears_menu_state(menu, NO).highlightedItem;
    NSMenu *submenu = item.submenu;
    return submenu != nil && pears_menu_state(submenu, NO).tracking;
}

static void pears_menu_schedule_pointer_exit(NSMenu *menu)
{
    PearsNSMenuState *state = pears_menu_state(menu, YES);
    [state.pointerExitTimer invalidate];
    __weak NSMenu *weakMenu = menu;
    NSTimer *timer = [NSTimer timerWithTimeInterval:0.12 repeats:YES
        block:^(NSTimer *firedTimer) {
            NSMenu *strongMenu = weakMenu;
            if (strongMenu == nil) {
                [firedTimer invalidate];
                return;
            }
            PearsNSMenuState *current = pears_menu_state(strongMenu, NO);
            if (current.pointerExitTimer != firedTimer || !current.tracking) {
                [firedTimer invalidate];
                return;
            }
            // A child popup can sit outside its parent window. Keep the parent
            // alive while that child is tracking; its exit will let this timer
            // dismiss the abandoned menu chain unless the pointer re-enters.
            if (pears_menu_has_tracking_submenu(strongMenu))
                return;
            current.pointerExitTimer = nil;
            [firedTimer invalidate];
            [strongMenu cancelTracking];
        }];
    state.pointerExitTimer = timer;
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

static void pears_menu_schedule_type_ahead_reset(NSMenu *menu)
{
    PearsNSMenuState *state = pears_menu_state(menu, YES);
    [state.typeAheadTimer invalidate];
    __weak NSMenu *weakMenu = menu;
    NSTimer *timer = [NSTimer timerWithTimeInterval:0.75 repeats:NO
        block:^(NSTimer *firedTimer) {
            NSMenu *strongMenu = weakMenu;
            if (strongMenu == nil)
                return;
            PearsNSMenuState *current = pears_menu_state(strongMenu, NO);
            if (current.typeAheadTimer != firedTimer)
                return;
            current.typeAheadTimer = nil;
            current.typeAheadPrefix = @"";
        }];
    state.typeAheadTimer = timer;
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

static void pears_menu_close_tracking(NSMenu *menu);
static void pears_menu_dispatch_tracking_item(NSMenu *menu, NSMenuItem *item);
static id pears_menu_action_target(SEL action, NSWindow *preferredWindow);

static unichar pears_menu_type_ahead_character(NSEvent *event)
{
    NSEventModifierFlags forbidden = NSEventModifierFlagCommand |
        NSEventModifierFlagControl | NSEventModifierFlagOption |
        NSEventModifierFlagFunction;
    if (event == nil || (event.modifierFlags & forbidden) != 0)
        return 0;

    // Prefer translated event text when an event provider supplies it.
    SEL charactersSelector = @selector(charactersIgnoringModifiers);
    if ([event respondsToSelector:charactersSelector]) {
        NSString *characters = ((id (*)(id, SEL))objc_msgSend)(event,
                                                               charactersSelector);
        if (characters.length == 1)
            return [[characters lowercaseString] characterAtIndex:0];
    }

    // The local WindowServer event currently carries hardware key codes only.
    // Keep a US ANSI fallback for common menu labels until text input is wired.
    static const struct { unsigned short keyCode; unichar character; } keys[] = {
        {0, 'a'}, {1, 's'}, {2, 'd'}, {3, 'f'}, {4, 'h'}, {5, 'g'},
        {6, 'z'}, {7, 'x'}, {8, 'c'}, {9, 'v'}, {11, 'b'}, {12, 'q'},
        {13, 'w'}, {14, 'e'}, {15, 'r'}, {16, 'y'}, {17, 't'},
        {18, '1'}, {19, '2'}, {20, '3'}, {21, '4'}, {22, '6'},
        {23, '5'}, {25, '9'}, {26, '7'}, {28, '8'}, {29, '0'},
        {31, 'o'}, {32, 'u'}, {34, 'i'}, {35, 'p'}, {37, 'l'},
        {38, 'j'}, {40, 'k'}, {45, 'n'}, {46, 'm'}, {49, ' '}
    };
    for (NSUInteger index = 0; index < sizeof(keys) / sizeof(keys[0]); index++) {
        if (keys[index].keyCode == event.keyCode)
            return keys[index].character;
    }
    return 0;
}

static void pears_menu_close_tracking(NSMenu *menu)
{
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    if (state == nil)
        return;
    BOOL wasTracking = state.tracking;
    // Mark this node closed before walking the child edge. Besides making
    // repeated cancellation idempotent, this breaks malformed submenu cycles.
    state.tracking = NO;
    // A child popup is a separate window; close it before releasing this
    // menu's tracking state so the menu chain cannot leave an orphan window.
    NSMenuItem *highlightedItem = state.highlightedItem;
    NSMenu *submenu = highlightedItem.submenu;
    if (submenu != nil && pears_menu_state(submenu, NO).tracking)
        pears_menu_close_tracking(submenu);
    [state.submenuTimer invalidate];
    state.submenuTimer = nil;
    [state.pointerExitTimer invalidate];
    state.pointerExitTimer = nil;
    state.pendingSubmenuItem = nil;
    state.pressedItem = nil;
    pears_menu_reset_type_ahead(menu);
    NSWindow *window = state.trackingWindow;
    NSWindow *previousKeyWindow = state.previousKeyWindow;
    state.highlightedItem = nil;
    state.trackingWindow = nil;
    state.previousKeyWindow = nil;
    state.trackingView = nil;
    if (window != nil) {
        [window orderOut:nil];
        [window close];
    }
    if (previousKeyWindow != nil && previousKeyWindow.isVisible &&
        [previousKeyWindow canBecomeKeyWindow])
        [previousKeyWindow makeKeyWindow];
    id<NSMenuDelegate> delegate = menu.delegate;
    SEL didCloseSelector = @selector(menuDidClose:);
    if (wasTracking && [delegate respondsToSelector:didCloseSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, didCloseSelector, menu);
}

@interface PearsNSMenuTrackingView : NSView
{
    NSTrackingRectTag _trackingRectTag;
    CGFloat _contentHeight;
    CGFloat _scrollOffset;
}
@property (nonatomic, weak) NSMenu *trackedMenu;
@property (nonatomic, copy) NSArray *rowItems;
@property (nonatomic, copy) NSArray *rowFrames;
- (instancetype)initWithMenu:(NSMenu *)menu width:(CGFloat)width;
- (NSMenuItem *)itemAtPoint:(NSPoint)point;
- (void)reloadRows;
- (void)setViewportHeight:(CGFloat)height;
- (void)scrollBy:(CGFloat)delta;
- (NSRect)visibleFrameForItem:(NSMenuItem *)item;
- (void)drawRowsInRect:(NSRect)dirtyRect;
- (void)keyDown:(NSEvent *)event;
- (void)scrollWheel:(NSEvent *)event;
@end

static void pears_menu_schedule_submenu(NSMenu *menu, NSMenuItem *item);
static void pears_menu_open_submenu(NSMenu *menu, NSMenuItem *item);

static CGFloat PearsMenuRowHeight(NSMenuItem *item)
{
    if (item.separatorItem)
        return 8.0;
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    CGFloat titleHeight = font == NULL ? 15.0 :
        (CGFloat)CTFontGetAscent(font) + (CGFloat)CTFontGetDescent(font);
    if (font != NULL)
        CFRelease(font);
    if (item.subtitle.length == 0)
        return MAX(22.0, titleHeight + 8.0);
    CTFontRef subtitleFont = CTFontCreateUIFontForLanguage(
        kCTFontUIFontSystem, 10.0, NULL);
    CGFloat subtitleHeight = subtitleFont == NULL ? 12.0 :
        (CGFloat)CTFontGetAscent(subtitleFont) +
        (CGFloat)CTFontGetDescent(subtitleFont);
    if (subtitleFont != NULL)
        CFRelease(subtitleFont);
    return MAX(34.0, titleHeight + subtitleHeight + 10.0);
}

@implementation PearsNSMenuTrackingView
- (instancetype)initWithMenu:(NSMenu *)menu width:(CGFloat)width
{
    CGFloat height = 6.0;
    NSMutableArray *items = [[NSMutableArray alloc] init];
    NSMutableArray *frames = [[NSMutableArray alloc] init];
    for (NSMenuItem *item in menu.itemArray) {
        if (item.hidden)
            continue;
        CGFloat rowHeight = PearsMenuRowHeight(item);
        height += rowHeight;
        [items addObject:item];
        [frames addObject:[NSValue valueWithRect:
            NSMakeRect(0.0, height - rowHeight, width, rowHeight)]];
    }
    height += 6.0;
    self = [super initWithFrame:NSMakeRect(0.0, 0.0, width, height)];
    if (self == nil)
        return nil;
    _trackedMenu = menu;
    _rowItems = [items copy];
    _rowFrames = [frames copy];
    _contentHeight = height;
    _trackingRectTag = [self addTrackingRect:self.bounds owner:self
                                    userData:NULL assumeInside:NO];
    return self;
}
- (void)dealloc
{
    if (_trackingRectTag > 0)
        [self removeTrackingRect:_trackingRectTag];
}
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (NSView *)hitTest:(NSPoint)point
{
    return NSPointInRect(point, self.bounds) ? self : nil;
}
- (NSMenuItem *)itemAtPoint:(NSPoint)point
{
    point.y += _scrollOffset;
    for (NSUInteger index = 0; index < _rowItems.count; index++) {
        if (NSPointInRect(point, [_rowFrames[index] rectValue]))
            return _rowItems[index];
    }
    return nil;
}
- (void)reloadRows
{
    NSMenu *menu = _trackedMenu;
    CGFloat width = self.bounds.size.width;
    CGFloat height = 6.0;
    NSMutableArray *items = [[NSMutableArray alloc] init];
    NSMutableArray *frames = [[NSMutableArray alloc] init];
    for (NSMenuItem *item in menu.itemArray) {
        if (item.hidden)
            continue;
        CGFloat rowHeight = PearsMenuRowHeight(item);
        height += rowHeight;
        [items addObject:item];
        [frames addObject:[NSValue valueWithRect:
            NSMakeRect(0.0, height - rowHeight, width, rowHeight)]];
    }
    height += 6.0;
    _contentHeight = height;
    CGFloat viewportHeight = MIN(height, self.frame.size.height);
    _scrollOffset = MIN(_scrollOffset, MAX(0.0, height - viewportHeight));
    self.frame = NSMakeRect(self.frame.origin.x, self.frame.origin.y, width,
                            viewportHeight);
    NSWindow *window = self.window;
    if (window != nil)
        [window setContentSize:NSMakeSize(width, viewportHeight)];
    _rowItems = [items copy];
    _rowFrames = [frames copy];
    NSMenuItem *selected = menu.highlightedItem;
    if (selected != nil && [_rowItems indexOfObjectIdenticalTo:selected] == NSNotFound)
        [menu highlightItem:nil];
    [self setNeedsDisplay:YES];
}
- (void)setViewportHeight:(CGFloat)height
{
    CGFloat viewportHeight = MIN(_contentHeight, MAX(1.0, height));
    self.frame = NSMakeRect(self.frame.origin.x, self.frame.origin.y,
                            self.frame.size.width, viewportHeight);
    _scrollOffset = MIN(_scrollOffset,
                        MAX(0.0, _contentHeight - viewportHeight));
    [self setNeedsDisplay:YES];
}
- (void)scrollBy:(CGFloat)delta
{
    CGFloat maximum = MAX(0.0, _contentHeight - self.bounds.size.height);
    CGFloat nextOffset = MIN(maximum, MAX(0.0, _scrollOffset + delta));
    if (nextOffset == _scrollOffset)
        return;
    _scrollOffset = nextOffset;
    [self setNeedsDisplay:YES];
}
- (NSRect)visibleFrameForItem:(NSMenuItem *)item
{
    NSUInteger index = [_rowItems indexOfObjectIdenticalTo:item];
    if (index == NSNotFound)
        return NSZeroRect;
    NSRect row = [_rowFrames[index] rectValue];
    row.origin.y -= _scrollOffset;
    return row;
}
- (void)setKeyboardHighlight:(NSMenuItem *)item
{
    PearsNSMenuState *state = pears_menu_state(_trackedMenu, NO);
    [state.submenuTimer invalidate];
    state.submenuTimer = nil;
    state.pendingSubmenuItem = nil;
    NSUInteger index = [_rowItems indexOfObjectIdenticalTo:item];
    if (index != NSNotFound) {
        NSRect row = [_rowFrames[index] rectValue];
        if (NSMinY(row) < _scrollOffset)
            [self scrollBy:NSMinY(row) - _scrollOffset];
        else if (NSMaxY(row) > _scrollOffset + self.bounds.size.height)
            [self scrollBy:NSMaxY(row) - (_scrollOffset + self.bounds.size.height)];
    }
    [_trackedMenu highlightItem:item];
    [self setNeedsDisplay:YES];
}
- (BOOL)isLiveSelectableItem:(NSMenuItem *)item
{
    if (item == nil || !item.enabled || item.hidden || item.separatorItem)
        return NO;
    NSInteger index = [_trackedMenu indexOfItem:item];
    return index >= 0 && [_trackedMenu itemAtIndex:index] == item;
}
- (void)moveKeyboardSelectionBy:(NSInteger)direction
{
    NSUInteger count = _rowItems.count;
    if (count == 0 || (direction != -1 && direction != 1))
        return;
    NSInteger current = _trackedMenu.highlightedItem == nil ? -1 :
        (NSInteger)[_rowItems indexOfObjectIdenticalTo:_trackedMenu.highlightedItem];
    for (NSUInteger step = 0; step < count; step++) {
        NSInteger next = current + direction;
        if (next < 0)
            next = (NSInteger)count - 1;
        else if ((NSUInteger)next >= count)
            next = 0;
        current = next;
        NSMenuItem *candidate = _rowItems[(NSUInteger)next];
        if (candidate.enabled && !candidate.hidden && !candidate.separatorItem) {
            [self setKeyboardHighlight:candidate];
            return;
        }
    }
}
- (void)moveKeyboardSelectionToEdge:(BOOL)lastItem
{
    NSInteger index = lastItem ? (NSInteger)_rowItems.count - 1 : 0;
    NSInteger step = lastItem ? -1 : 1;
    while (index >= 0 && (NSUInteger)index < _rowItems.count) {
        NSMenuItem *candidate = _rowItems[(NSUInteger)index];
        if (candidate.enabled && !candidate.hidden && !candidate.separatorItem) {
            [self setKeyboardHighlight:candidate];
            return;
        }
        index += step;
    }
}
- (void)moveKeyboardSelectionByPage:(NSInteger)direction
{
    if (direction != -1 && direction != 1)
        return;
    NSUInteger rows = MAX((NSUInteger)1,
        (NSUInteger)(self.bounds.size.height / 22.0) - 1);
    for (NSUInteger step = 0; step < rows; step++)
        [self moveKeyboardSelectionBy:direction];
}
- (void)activateKeyboardSelection
{
    NSMenuItem *item = _trackedMenu.highlightedItem;
    if (item == nil || !item.enabled || item.hidden || item.separatorItem)
        return;
    if (item.hasSubmenu) {
        pears_menu_open_submenu(_trackedMenu, item);
        return;
    }
    NSInteger index = [_trackedMenu indexOfItem:item];
    if (index >= 0)
        [_trackedMenu performActionForItemAtIndex:index];
}
- (void)returnToParentMenu
{
    pears_menu_reset_type_ahead(_trackedMenu);
    NSMenu *parent = _trackedMenu.supermenu;
    NSInteger index = parent == nil ? -1 : [parent indexOfItemWithSubmenu:_trackedMenu];
    if (parent == nil || index < 0) {
        [_trackedMenu cancelTracking];
        return;
    }
    NSMenuItem *parentItem = [parent itemAtIndex:index];
    [parent highlightItem:parentItem];
    id parentView = pears_menu_state(parent, NO).trackingView;
    if ([parentView respondsToSelector:@selector(setNeedsDisplay:)])
        [parentView setNeedsDisplay:YES];
    [_trackedMenu cancelTracking];
}
- (BOOL)selectByTypeAhead:(NSEvent *)event
{
    unichar character = pears_menu_type_ahead_character(event);
    if (character == 0)
        return NO;

    NSString *typedCharacter = [[NSString alloc] initWithCharacters:&character length:1];
    PearsNSMenuState *state = pears_menu_state(_trackedMenu, YES);
    NSString *oldPrefix = state.typeAheadPrefix ?: @"";
    BOOL repeatedCharacter = oldPrefix.length == 1 &&
        [[oldPrefix lowercaseString] isEqualToString:typedCharacter];
    NSString *prefix = repeatedCharacter ? typedCharacter :
        [oldPrefix stringByAppendingString:typedCharacter];
    NSInteger current = _trackedMenu.highlightedItem == nil ? -1 :
        (NSInteger)[_rowItems indexOfObjectIdenticalTo:_trackedMenu.highlightedItem];
    NSUInteger firstIndex = repeatedCharacter && current >= 0 ?
        ((NSUInteger)current + 1) % _rowItems.count : 0;

    for (NSUInteger step = 0; step < _rowItems.count; step++) {
        NSUInteger index = (firstIndex + step) % _rowItems.count;
        NSMenuItem *candidate = _rowItems[index];
        NSString *title = candidate.title ?: @"";
        if (!candidate.enabled || candidate.hidden || candidate.separatorItem ||
            title.length < prefix.length ||
            ![[title lowercaseString] hasPrefix:[prefix lowercaseString]])
            continue;
        // `_rowItems` is a tracking snapshot. Title accessors can run client
        // code and mutate the live menu, so only accept rows still owned here.
        if (![self isLiveSelectableItem:candidate])
            continue;
        state.typeAheadPrefix = prefix;
        pears_menu_schedule_type_ahead_reset(_trackedMenu);
        [self setKeyboardHighlight:candidate];
        if (_trackedMenu.highlightedItem == candidate)
            return YES;
    }

    // A stale multi-character prefix should not swallow a useful new first
    // character. Retry with only this key before clearing the buffer.
    if (oldPrefix.length > 0 && !repeatedCharacter) {
        for (NSUInteger index = 0; index < _rowItems.count; index++) {
            NSMenuItem *candidate = _rowItems[index];
            NSString *title = candidate.title ?: @"";
            if (!candidate.enabled || candidate.hidden || candidate.separatorItem ||
                title.length == 0 ||
                ![[title lowercaseString] hasPrefix:typedCharacter])
                continue;
            if (![self isLiveSelectableItem:candidate])
                continue;
            state.typeAheadPrefix = typedCharacter;
            pears_menu_schedule_type_ahead_reset(_trackedMenu);
            [self setKeyboardHighlight:candidate];
            if (_trackedMenu.highlightedItem == candidate)
                return YES;
        }
    }
    pears_menu_reset_type_ahead(_trackedMenu);
    return YES;
}
- (void)keyDown:(NSEvent *)event
{
    if (event == nil) {
        [super keyDown:event];
        return;
    }
    // Validation callbacks are allowed to change titles, enabled state, or
    // membership. Refresh the live menu before resolving this input.
    [_trackedMenu update];
    switch (event.keyCode) {
    case 126: // Up
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionBy:-1];
        return;
    case 125: // Down
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionBy:1];
        return;
    case 115: // Home
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionToEdge:NO];
        return;
    case 119: // End
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionToEdge:YES];
        return;
    case 116: // Page Up
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionByPage:-1];
        return;
    case 121: // Page Down
        pears_menu_reset_type_ahead(_trackedMenu);
        [self moveKeyboardSelectionByPage:1];
        return;
    case 124: // Right
        pears_menu_reset_type_ahead(_trackedMenu);
        if (_trackedMenu.highlightedItem.hasSubmenu)
            pears_menu_open_submenu(_trackedMenu, _trackedMenu.highlightedItem);
        return;
    case 123: // Left
        [self returnToParentMenu];
        return;
    case 36: // Return
    case 76: // Keypad Enter
        pears_menu_reset_type_ahead(_trackedMenu);
        [self activateKeyboardSelection];
        return;
    case 49: // Space
        if ((pears_menu_state(_trackedMenu, NO).typeAheadPrefix ?: @"").length > 0) {
            if ([self selectByTypeAhead:event])
                return;
        } else {
            pears_menu_reset_type_ahead(_trackedMenu);
            [self activateKeyboardSelection];
            return;
        }
        return;
    case 53: // Escape
        [_trackedMenu cancelTracking];
        return;
    default:
        if ([_trackedMenu performKeyEquivalent:event]) {
            pears_menu_reset_type_ahead(_trackedMenu);
            return;
        }
        if ([self selectByTypeAhead:event])
            return;
        [super keyDown:event];
        return;
    }
}
- (void)updateHighlightAtEvent:(NSEvent *)event
{
    [_trackedMenu update];
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSMenuItem *item = [self itemAtPoint:point];
    // The row view is a snapshot. Revalidate its item against the live menu
    // before allowing pointer motion or release to select and dispatch it.
    if (item != nil && ([_trackedMenu indexOfItem:item] < 0 || !item.enabled ||
                        item.hidden || item.separatorItem))
        item = nil;
    if (_trackedMenu.highlightedItem != item) {
        [_trackedMenu highlightItem:item];
        if (item.hasSubmenu)
            pears_menu_schedule_submenu(_trackedMenu, item);
        else {
            PearsNSMenuState *state = pears_menu_state(_trackedMenu, NO);
            [state.submenuTimer invalidate];
            state.submenuTimer = nil;
            state.pendingSubmenuItem = nil;
        }
        [self setNeedsDisplay:YES];
    }
}
- (void)drawRect:(NSRect)dirtyRect
{
    [[NSColor windowBackgroundColor] set];
    NSRectFill(self.bounds);
    [self drawRowsInRect:dirtyRect];
    CGFloat maximumOffset = MAX(0.0, _contentHeight - self.bounds.size.height);
    if (maximumOffset > 0.0) {
        // Tahoe-style edge affordances remain visible over the scrolling
        // content, while the narrow right gutter reports the full scroll range.
        CGFloat edgeHeight = MIN(12.0, self.bounds.size.height * 0.5);
        NSColor *edgeColor = [NSColor grayColor];
        [edgeColor set];
        if (_scrollOffset > 0.0) {
            NSRectFill(NSMakeRect(0.0, 0.0, self.bounds.size.width, 1.0));
            [@"⌃" drawAtPoint:NSMakePoint(NSMidX(self.bounds) - 4.0, 0.0)
                withAttributes:@{ @"NSFont": [NSFont systemFontOfSize:9.0],
                                  @"NSColor": edgeColor }];
        }
        if (_scrollOffset < maximumOffset) {
            NSRectFill(NSMakeRect(0.0, NSMaxY(self.bounds) - 1.0,
                                  self.bounds.size.width, 1.0));
            [@"⌄" drawAtPoint:NSMakePoint(NSMidX(self.bounds) - 4.0,
                NSMaxY(self.bounds) - edgeHeight) withAttributes:@{
                    @"NSFont": [NSFont systemFontOfSize:9.0],
                    @"NSColor": edgeColor
                }];
        }
        CGFloat trackHeight = MAX(1.0, self.bounds.size.height - 4.0);
        CGFloat thumbHeight = MAX(12.0, trackHeight *
            self.bounds.size.height / MAX(self.bounds.size.height, _contentHeight));
        CGFloat thumbTravel = MAX(0.0, trackHeight - thumbHeight);
        CGFloat thumbY = 2.0 + thumbTravel * _scrollOffset / maximumOffset;
        NSRectFill(NSMakeRect(NSMaxX(self.bounds) - 3.0, thumbY, 2.0,
                              thumbHeight));
    }
    [[NSColor grayColor] set];
    NSFrameRect(self.bounds);
}
- (void)drawRowsInRect:(NSRect)dirtyRect
{
    NSMenuItem *highlighted = _trackedMenu.highlightedItem;
    NSFont *font = [NSFont systemFontOfSize:13.0];
    NSFont *subtitleFont = [NSFont systemFontOfSize:10.0];
    CGFloat markColumn = 24.0;
    CGFloat trailingColumn = 24.0;
    for (NSUInteger index = 0; index < _rowItems.count; index++) {
        NSMenuItem *item = _rowItems[index];
        NSRect row = [_rowFrames[index] rectValue];
        row.origin.y -= _scrollOffset;
        if (!NSIntersectsRect(row, dirtyRect))
            continue;
        if (item.separatorItem) {
            [[NSColor grayColor] set];
            NSRectFill(NSMakeRect(NSMinX(row) + 8.0, NSMidY(row),
                                  MAX(0.0, NSWidth(row) - 16.0), 1.0));
            continue;
        }
        BOOL isHighlighted = item == highlighted;
        if (isHighlighted) {
            [[NSColor selectedControlColor] set];
            NSRectFill(NSInsetRect(row, 2.0, 1.0));
        }
        NSColor *textColor = item.enabled ? [NSColor controlTextColor] :
                                            [NSColor disabledControlTextColor];
        [textColor set];
        CGFloat leadingX = 8.0 + MAX(0, item.indentationLevel) * 12.0;
        NSImage *stateImage = item.state > 0 ? item.onStateImage :
            (item.state < 0 ? item.mixedStateImage : item.offStateImage);
        NSImage *markImage = stateImage ?: item.image;
        if (markImage != nil) {
            NSSize imageSize = markImage.size;
            CGFloat scale = MIN(16.0 / MAX(1.0, imageSize.width),
                                16.0 / MAX(1.0, imageSize.height));
            NSRect imageRect = NSMakeRect(leadingX, NSMidY(row) -
                MIN(16.0, imageSize.height * scale) * 0.5,
                MIN(16.0, imageSize.width * scale),
                MIN(16.0, imageSize.height * scale));
            [markImage drawInRect:imageRect fromRect:NSZeroRect
                        operation:2 fraction:1.0];
        } else if (item.state != 0) {
            NSString *mark = item.state < 0 ? @"–" : @"✓";
            [mark drawAtPoint:NSMakePoint(leadingX + 3.0, NSMidY(row) - 8.0)
                withAttributes:@{ @"NSFont": font, @"NSColor": textColor }];
        }
        CGFloat titleX = MAX(markColumn, leadingX + 21.0);
        NSString *equivalent = item.keyEquivalent ?: @"";
        NSString *shownKey = equivalent;
        if (item.keyEquivalentModifierMask & NSEventModifierFlagCommand)
            shownKey = [NSString stringWithFormat:@"⌘%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagOption)
            shownKey = [NSString stringWithFormat:@"⌥%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagShift)
            shownKey = [NSString stringWithFormat:@"⇧%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagControl)
            shownKey = [NSString stringWithFormat:@"⌃%@", shownKey];
        CGFloat shortcutWidth = equivalent.length == 0 ? 0.0 :
            [shownKey sizeWithAttributes:@{ @"NSFont": font }].width + 10.0;
        NSString *title = item.attributedTitle.string ?: item.title ?: @"";
        if (item.subtitle.length == 0) {
            [title drawAtPoint:NSMakePoint(titleX, NSMidY(row) - 8.0)
                withAttributes:@{ @"NSFont": font, @"NSColor": textColor }];
        } else {
            [title drawAtPoint:NSMakePoint(titleX, NSMinY(row) + 4.0)
                withAttributes:@{ @"NSFont": font, @"NSColor": textColor }];
            [item.subtitle drawAtPoint:NSMakePoint(titleX, NSMaxY(row) - 14.0)
                withAttributes:@{ @"NSFont": subtitleFont, @"NSColor": textColor }];
        }
        if (shortcutWidth > 0.0) {
            [shownKey drawAtPoint:NSMakePoint(NSMaxX(row) - trailingColumn -
                shortcutWidth + 10.0, NSMidY(row) - 8.0)
                withAttributes:@{ @"NSFont": font, @"NSColor": textColor }];
        }
        if (item.hasSubmenu) {
            NSString *arrow = self.userInterfaceLayoutDirection == 1 ? @"‹" : @"›";
            [arrow drawAtPoint:NSMakePoint(NSMaxX(row) - 16.0,
                NSMidY(row) - 8.0) withAttributes:@{
                    @"NSFont": font, @"NSColor": textColor
                }];
        }
    }
}
- (void)mouseMoved:(NSEvent *)event { [self updateHighlightAtEvent:event]; }
- (void)mouseEntered:(NSEvent *)event
{
    PearsNSMenuState *state = pears_menu_state(_trackedMenu, NO);
    [state.pointerExitTimer invalidate];
    state.pointerExitTimer = nil;
    [self updateHighlightAtEvent:event];
}
- (void)mouseExited:(NSEvent *)event
{
    (void)event;
    PearsNSMenuState *state = pears_menu_state(_trackedMenu, NO);
    [state.submenuTimer invalidate];
    state.submenuTimer = nil;
    state.pendingSubmenuItem = nil;
    if (!pears_menu_has_tracking_submenu(_trackedMenu) && _trackedMenu.highlightedItem != nil) {
        [_trackedMenu highlightItem:nil];
        [self setNeedsDisplay:YES];
    }
    pears_menu_schedule_pointer_exit(_trackedMenu);
}
- (void)mouseDown:(NSEvent *)event
{
    [self updateHighlightAtEvent:event];
    pears_menu_state(_trackedMenu, YES).pressedItem =
        _trackedMenu.highlightedItem;
}
- (void)mouseDragged:(NSEvent *)event { [self updateHighlightAtEvent:event]; }
- (void)mouseUp:(NSEvent *)event
{
    [self updateHighlightAtEvent:event];
    PearsNSMenuState *state = pears_menu_state(_trackedMenu, NO);
    NSMenuItem *pressedItem = state.pressedItem;
    state.pressedItem = nil;
    NSMenuItem *item = _trackedMenu.highlightedItem;
    if (item == nil || item != pressedItem)
        [_trackedMenu cancelTracking];
    else if (item.hasSubmenu) {
        // Submenus open from a stable hover timer, not from button release.
        // Keep the parent popup alive so the pointer can move into the child.
    } else {
        NSInteger index = [_trackedMenu indexOfItem:item];
        if (index >= 0 && [_trackedMenu itemAtIndex:index] == item &&
            item.enabled && !item.hidden && !item.separatorItem &&
            item.action != NULL)
            pears_menu_dispatch_tracking_item(_trackedMenu, item);
    }
}
- (void)scrollWheel:(NSEvent *)event
{
    CGFloat delta = event.scrollingDeltaY;
    if (delta != 0.0)
        [self scrollBy:-delta * 2.0];
}
@end

static void pears_menu_refresh_tracking_rows(NSMenu *menu)
{
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    id view = state.trackingView;
    SEL reloadSelector = @selector(reloadRows);
    if (state.tracking && [view respondsToSelector:reloadSelector])
        ((void (*)(id, SEL))objc_msgSend)(view, reloadSelector);
}

static void pears_menu_dispatch_tracking_item(NSMenu *menu, NSMenuItem *item)
{
    NSInteger index = [menu indexOfItem:item];
    if (index < 0 || [menu itemAtIndex:index] != item || !item.enabled ||
        item.hidden || item.separatorItem)
        return;

    NSMenu *root = menu;
    NSMenu *visited[64] = { nil };
    NSUInteger depth = 0;
    while (root.supermenu != nil && depth < 64) {
        BOOL seen = NO;
        for (NSUInteger i = 0; i < depth; i++)
            seen |= visited[i] == root;
        if (seen)
            break;
        visited[depth++] = root;
        root = root.supermenu;
    }

    // Popups are non-modal in this backend. Finish the entire open menu chain
    // before invoking the command, while retaining the original responder for
    // target resolution.
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    NSWindow *preferredWindow = state.previousKeyWindow;
    id popupOwner = state.popupOwner;
    id selectionHandler = objc_getAssociatedObject(menu, &PearsPopupSelectionHandlerKey);
    if (preferredWindow != nil)
        pears_menu_state(root, YES).previousKeyWindow = preferredWindow;
    pears_menu_close_tracking(root);
    if (menu != root)
        pears_menu_close_tracking(menu);
    if (selectionHandler != nil) {
        void (^handler)(NSMenuItem *) = selectionHandler;
        handler(item);
    } else if (popupOwner != nil &&
               [popupOwner respondsToSelector:@selector(selectItem:)])
        ((void (*)(id, SEL, id))objc_msgSend)(popupOwner, @selector(selectItem:), item);
    id target = item.target ?: pears_menu_action_target(item.action, preferredWindow);
    if (target != nil && item.action != NULL && [target respondsToSelector:item.action])
        ((void (*)(id, SEL, id))objc_msgSend)(target, item.action, item);
}

static void pears_menu_open_submenu(NSMenu *menu, NSMenuItem *item)
{
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    id viewObject = state.trackingView;
    if (!state.tracking || state.highlightedItem != item || !item.enabled ||
        item.hidden || !item.hasSubmenu ||
        ![viewObject isKindOfClass:[PearsNSMenuTrackingView class]])
        return;
    PearsNSMenuTrackingView *view = viewObject;
    NSUInteger index = [view.rowItems indexOfObjectIdenticalTo:item];
    NSWindow *window = state.trackingWindow;
    if (index == NSNotFound || window == nil || !window.isVisible)
        return;
    NSRect row = [view visibleFrameForItem:item];
    NSPoint anchor = NSMakePoint(view.bounds.size.width,
                                 row.origin.y + row.size.height * 0.5);
    NSPoint screenPoint = [window convertPointToScreen:
        [view convertPoint:anchor toView:nil]];
    [item.submenu popUpMenuPositioningItem:nil atLocation:screenPoint inView:nil];
}

static void pears_menu_schedule_submenu(NSMenu *menu, NSMenuItem *item)
{
    PearsNSMenuState *state = pears_menu_state(menu, YES);
    [state.submenuTimer invalidate];
    state.submenuTimer = nil;
    state.pendingSubmenuItem = item;
    __weak NSMenu *weakMenu = menu;
    __weak NSMenuItem *weakItem = item;
    NSTimer *timer = [NSTimer timerWithTimeInterval:0.30 repeats:NO
        block:^(NSTimer *firedTimer) {
            NSMenu *strongMenu = weakMenu;
            NSMenuItem *strongItem = weakItem;
            if (strongMenu == nil || strongItem == nil)
                return;
            PearsNSMenuState *current = pears_menu_state(strongMenu, NO);
            if (current == nil || current.submenuTimer != firedTimer ||
                current.pendingSubmenuItem != strongItem)
                return;
            current.submenuTimer = nil;
            current.pendingSubmenuItem = nil;
            pears_menu_open_submenu(strongMenu, strongItem);
        }];
    state.submenuTimer = timer;
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

static PearsNSMenuState *pears_menu_state(NSMenu *menu, BOOL create)
{
    PearsNSMenuState *state = objc_getAssociatedObject(
        menu, &PearsNSMenuStateAssociationKey);
    if (state == nil && create) {
        state = [[PearsNSMenuState alloc] init];
        state.autoenablesItems = 1;
        objc_setAssociatedObject(menu, &PearsNSMenuStateAssociationKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static CGFloat pears_menu_title_width(NSString *title)
{
    if (title.length == 0)
        return 0.0;

    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,
                                                    13.0, NULL);
    if (font == NULL)
        return 0.0;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:title attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    CFRelease(font);
    if (line == NULL)
        return 0.0;
    double width = CTLineGetTypographicBounds(line, NULL, NULL, NULL);
    CFRelease(line);
    return isfinite(width) && width > 0.0 ? (CGFloat)width : 0.0;
}

static BOOL pears_menu_key_equivalent_input(id input, NSString **characters,
                                            unsigned long long *modifierFlags,
                                            BOOL *requiresModifierMatch)
{
    if ([input isKindOfClass:[NSString class]]) {
        *characters = input;
        *modifierFlags = 0;
        *requiresModifierMatch = NO;
        return [*characters length] != 0;
    }
    SEL typeSelector = @selector(type);
    SEL modifiersSelector = @selector(modifierFlags);
    SEL charactersSelector = @selector(charactersIgnoringModifiers);
    if (![input respondsToSelector:typeSelector] ||
        ![input respondsToSelector:modifiersSelector] ||
        ![input respondsToSelector:charactersSelector])
        return NO;

    NSEventType (*getType)(id, SEL) = (NSEventType (*)(id, SEL))objc_msgSend;
    unsigned long long (*getModifiers)(id, SEL) =
        (unsigned long long (*)(id, SEL))objc_msgSend;
    NSString *(*getCharacters)(id, SEL) =
        (NSString *(*)(id, SEL))objc_msgSend;
    if (getType(input, typeSelector) != NSEventTypeKeyDown)
        return NO;
    *modifierFlags = getModifiers(input, modifiersSelector);
    *characters = getCharacters(input, charactersSelector);
    if ([*characters length] == 0 &&
        [input respondsToSelector:@selector(characters)]) {
        NSString *(*getTranslated)(id, SEL) =
            (NSString *(*)(id, SEL))objc_msgSend;
        *characters = getTranslated(input, @selector(characters));
    }
    if ([*characters length] == 0) {
        SEL keyCodeSelector = @selector(keyCode);
        if ([input respondsToSelector:keyCodeSelector]) {
            unsigned short (*getKeyCode)(id, SEL) =
                (unsigned short (*)(id, SEL))objc_msgSend;
            TISInputSourceRef (*copyLayoutSource)(void) =
                (TISInputSourceRef (*)(void))dlsym(
                    RTLD_DEFAULT, "TISCopyCurrentKeyboardLayoutInputSource");
            void *(*layoutProperty)(TISInputSourceRef, CFStringRef) =
                (void *(*)(TISInputSourceRef, CFStringRef))dlsym(
                    RTLD_DEFAULT, "TISGetInputSourceProperty");
            UInt8 (*keyboardType)(void) =
                (UInt8 (*)(void))dlsym(RTLD_DEFAULT, "LMGetKbdType");
            const CFStringRef *unicodeLayoutKey =
                (const CFStringRef *)dlsym(RTLD_DEFAULT,
                    "kTISPropertyUnicodeKeyLayoutData");
            TISInputSourceRef source = copyLayoutSource != NULL ?
                copyLayoutSource() : NULL;
            CFDataRef layoutData = (source != NULL && layoutProperty != NULL &&
                unicodeLayoutKey != NULL) ?
                (CFDataRef)layoutProperty(source, *unicodeLayoutKey) : NULL;
            if (layoutData != NULL && CFGetTypeID(layoutData) == CFDataGetTypeID() &&
                CFDataGetLength(layoutData) > 0 && keyboardType != NULL) {
                UInt32 deadKeyState = 0;
                UniChar translated[8] = { 0 };
                UniCharCount translatedLength = 0;
                UInt32 keyModifiers = 0;
                if (*modifierFlags & NSEventModifierFlagShift)
                    keyModifiers |= shiftKey;
                if (*modifierFlags & NSEventModifierFlagOption)
                    keyModifiers |= optionKey;
                if (*modifierFlags & NSEventModifierFlagControl)
                    keyModifiers |= controlKey;
                if (*modifierFlags & NSEventModifierFlagCommand)
                    keyModifiers |= cmdKey;
                OSStatus status = UCKeyTranslate(
                    (const UCKeyboardLayout *)CFDataGetBytePtr(layoutData),
                    getKeyCode(input, keyCodeSelector), kUCKeyActionDown,
                    keyModifiers >> 8, keyboardType(),
                    kUCKeyTranslateNoDeadKeysMask, &deadKeyState,
                    (UniCharCount)(sizeof(translated) / sizeof(translated[0])),
                    &translatedLength, translated);
                if (status == noErr && translatedLength > 0)
                    *characters = [[NSString alloc] initWithCharacters:translated
                                                                 length:translatedLength];
            }
            if (source != NULL)
                CFRelease(source);
        }
    }
    if ([*characters length] == 0)
        return NO;
    *requiresModifierMatch = YES;
    return [*characters length] != 0;
}

static BOOL pears_menu_key_equivalent_matches(NSString *itemEquivalent,
                                               NSString *eventCharacters)
{
    if (itemEquivalent == nil || eventCharacters == nil)
        return NO;
    // Key equivalents are letters independent of the character casing used by
    // the event payload; the modifier mask carries the Shift distinction.
    return [itemEquivalent caseInsensitiveCompare:eventCharacters] ==
           NSOrderedSame;
}

static id pears_menu_action_target(SEL action, NSWindow *preferredWindow)
{
    if (action == NULL || NSApp == nil)
        return nil;

    NSWindow *window = preferredWindow ?: NSApp.keyWindow;
    NSResponder *responder = window.firstResponder;
    id __strong visited[128] = { nil };
    NSUInteger count = 0;
    while (responder != nil && count < sizeof(visited) / sizeof(visited[0])) {
        BOOL alreadyVisited = NO;
        for (NSUInteger index = 0; index < count; index++) {
            if (visited[index] == responder) {
                alreadyVisited = YES;
                break;
            }
        }
        if (alreadyVisited)
            break;
        visited[count++] = responder;
        if ([responder respondsToSelector:action])
            return responder;
        responder = responder.nextResponder;
    }
    return [NSApp respondsToSelector:action] ? NSApp : nil;
}

static BOOL pears_menu_perform_action(NSMenu *menu, NSMenuItem *item,
                                      BOOL allowHidden)
{
    if (item == nil || !item.enabled || (item.hidden && !allowHidden) ||
        item.separatorItem || item.action == NULL)
        return NO;
    PearsNSMenuState *state = pears_menu_state(menu, NO);
    id target = item.target ?: pears_menu_action_target(
        item.action, state.previousKeyWindow);
    if (target == nil || ![target respondsToSelector:item.action])
        return NO;

    [menu cancelTracking];
    ((void (*)(id, SEL, id))objc_msgSend)(target, item.action, item);
    return YES;
}

@implementation NSMenu

+ (void)popUpContextMenu:(NSMenu *)menu withEvent:(NSEvent *)event
                 forView:(id)view
{
    [menu popUpContextMenuWithEvent:event forView:view];
}

- (void)popUpContextMenuWithEvent:(NSEvent *)event forView:(id)view
{
    if (event == nil)
        return;
    SEL locationSelector = @selector(locationInWindow);
    if (![event respondsToSelector:locationSelector])
        return;
    NSPoint (*getLocation)(id, SEL) = (NSPoint (*)(id, SEL))objc_msgSend;
    (void)[self popUpMenuPositioningItem:nil
        atLocation:getLocation(event, locationSelector) inView:view];
}

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super init];
    if (self != nil) {
        _title = [title copy] ?: @"";
        _itemArray = [[NSMutableArray alloc] init];
        (void)pears_menu_state(self, YES);
    }
    return self;
}

- (NSString *)title { return _title; }

- (void)setTitle:(NSString *)title
{
    _title = [title copy] ?: @"";
}

- (NSArray *)itemArray { return _itemArray; }
- (void)setItemArray:(NSArray *)items
{
    if (items == _itemArray)
        return;
    NSArray *snapshot = [items copy] ?: @[];
    NSMutableArray *uniqueItems = [[NSMutableArray alloc] initWithCapacity:
        snapshot.count];
    for (id candidate in snapshot) {
        if (![candidate isKindOfClass:[NSMenuItem class]] ||
            ![candidate pearsCanJoinMenu:self] ||
            [uniqueItems indexOfObjectIdenticalTo:candidate] != NSNotFound)
            return;
        [uniqueItems addObject:candidate];
    }

    [self removeAllItems];
    for (NSMenuItem *item in uniqueItems)
        [self addItem:item];
}
- (NSInteger)numberOfItems { return (NSInteger)[_itemArray count]; }
- (NSMenu *)supermenu { return _supermenu; }
- (void)setSupermenu:(NSMenu *)supermenu
{
    for (NSMenu *ancestor = supermenu; ancestor != nil;
         ancestor = ancestor.supermenu) {
        if (ancestor == self)
            return;
    }
    _supermenu = supermenu;
}

- (id<NSMenuDelegate>)delegate { return pears_menu_state(self, YES).delegate; }
- (void)setDelegate:(id<NSMenuDelegate>)delegate
{
    pears_menu_state(self, YES).delegate = delegate;
}
- (signed char)autoenablesItems
{
    return pears_menu_state(self, YES).autoenablesItems;
}
- (void)setAutoenablesItems:(signed char)autoenablesItems
{
    pears_menu_state(self, YES).autoenablesItems = autoenablesItems != 0;
    if (autoenablesItems)
        [self update];
}
- (NSSize)size
{
    CGFloat width = 128.0;
    CGFloat height = 12.0;
    for (NSMenuItem *item in _itemArray) {
        if (item.hidden)
            continue;
        height += PearsMenuRowHeight(item);
        if (!item.separatorItem) {
            CGFloat titleWidth = pears_menu_title_width(
                item.attributedTitle.string ?: item.title) + 48.0 +
                MAX(0, item.indentationLevel) * 12.0;
            CGFloat subtitleWidth = pears_menu_title_width(item.subtitle);
            NSString *shownKey = item.keyEquivalent ?: @"";
            if (item.keyEquivalentModifierMask & NSEventModifierFlagCommand)
                shownKey = [NSString stringWithFormat:@"⌘%@", shownKey];
            if (item.keyEquivalentModifierMask & NSEventModifierFlagOption)
                shownKey = [NSString stringWithFormat:@"⌥%@", shownKey];
            if (item.keyEquivalentModifierMask & NSEventModifierFlagShift)
                shownKey = [NSString stringWithFormat:@"⇧%@", shownKey];
            if (item.keyEquivalentModifierMask & NSEventModifierFlagControl)
                shownKey = [NSString stringWithFormat:@"⌃%@", shownKey];
            CGFloat shortcutWidth = pears_menu_title_width(shownKey);
            // Menu columns reserve independent space for subtitles and the
            // shortcut rather than letting long labels overlap either one.
            width = MAX(width, titleWidth + subtitleWidth +
                (subtitleWidth > 0.0 ? 12.0 : 0.0) +
                (shortcutWidth > 0.0 ? shortcutWidth + 40.0 : 0.0) +
                (item.hasSubmenu ? 18.0 : 0.0));
        }
    }
    return NSMakeSize(MAX(width, (CGFloat)self.minimumWidth), height);
}
- (double)minimumWidth
{
    return pears_menu_state(self, NO).minimumWidth;
}
- (void)setMinimumWidth:(double)minimumWidth
{
    // A non-finite or negative width cannot produce a useful popup geometry.
    // Keep the constraint normalized so size remains finite and growable.
    pears_menu_state(self, YES).minimumWidth =
        isfinite(minimumWidth) && minimumWidth > 0.0 ? minimumWidth : 0.0;
}

- (NSInteger)indexOfItem:(NSMenuItem *)item
{
    NSUInteger index = [_itemArray indexOfObjectIdenticalTo:item];
    return index == NSNotFound ? -1 : (NSInteger)index;
}

- (NSInteger)indexOfItemWithRepresentedObject:(id)object
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] representedObject] == object)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithSubmenu:(NSMenu *)submenu
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] submenu] == submenu)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTag:(NSInteger)tag
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] tag] == tag)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        if (item.target == target && item.action == action)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTitle:(NSString *)title
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        if (!item.hidden && [item.title isEqualToString:title])
            return (NSInteger)index;
    }
    return -1;
}

- (NSMenuItem *)itemWithTitle:(NSString *)title
{
    NSInteger index = [self indexOfItemWithTitle:title];
    return index < 0 ? nil : [self itemAtIndex:index];
}

- (NSMenuItem *)itemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return nil;
    return [_itemArray objectAtIndex:(NSUInteger)index];
}

- (void)addItem:(NSMenuItem *)item
{
    [self insertItem:item atIndex:self.numberOfItems];
}

- (void)insertItem:(NSMenuItem *)item atIndex:(NSInteger)index
{
    // Tahoe rejects indexes outside the current insertion range. Do this
    // before detaching the item, so an invalid move leaves its owner intact.
    if (index < 0 || index > self.numberOfItems || ![item pearsCanJoinMenu:self])
        return;

    NSMenu *previousMenu = item.menu;
    NSInteger previousIndex = previousMenu == nil ? -1 :
        [previousMenu indexOfItem:item];
    if (previousIndex < 0 && previousMenu != nil)
        [item setMenu:nil];
    else if (previousMenu != nil && previousMenu != self)
        [previousMenu removeItem:item];
    else if (previousMenu == self)
        [_itemArray removeObjectIdenticalTo:item];

    // An existing item can be moved to the old end index. Removing it first
    // shortens this array by one, so clamp that valid pre-removal index to the
    // new end rather than asking NSMutableArray to insert out of bounds.
    if (index > self.numberOfItems)
        index = self.numberOfItems;
    [_itemArray insertObject:item atIndex:(NSUInteger)index];
    [item setMenu:self];
    pears_menu_refresh_tracking_rows(self);
}

- (NSMenuItem *)addItemWithTitle:(NSString *)title
                          action:(SEL)action
                   keyEquivalent:(NSString *)keyEquivalent
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
                                                  action:action
                                           keyEquivalent:keyEquivalent];
    [self addItem:item];
    return item;
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)title
                              action:(SEL)action
                       keyEquivalent:(NSString *)keyEquivalent
                             atIndex:(NSInteger)index
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
                                                  action:action
                                           keyEquivalent:keyEquivalent];
    [self insertItem:item atIndex:index];
    return item;
}

- (void)removeItem:(NSMenuItem *)item
{
    if (item == nil)
        return;
    NSUInteger index = [_itemArray indexOfObjectIdenticalTo:item];
    // A highlighted row can own a live submenu popup. Clear the selection
    // while the item is still a member so highlightItem: can close that child
    // and release the menu's weak selection consistently.
    if (index != NSNotFound && self.highlightedItem == item)
        [self highlightItem:nil];
    if (index != NSNotFound)
        [_itemArray removeObjectAtIndex:index];
    if (index != NSNotFound && item.menu == self)
        [item setMenu:nil];
    if (index != NSNotFound)
        pears_menu_refresh_tracking_rows(self);
}

- (void)removeItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (item != nil)
        [self removeItem:item];
}

- (void)performActionForItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (pears_menu_state(self, NO).tracking)
        pears_menu_dispatch_tracking_item(self, item);
    else
        (void)pears_menu_perform_action(self, item, NO);
}

- (NSMenuItem *)highlightedItem
{
    return pears_menu_state(self, NO).highlightedItem;
}

- (void)highlightItem:(NSMenuItem *)item
{
    if (item != nil && ([self indexOfItem:item] < 0 || !item.enabled ||
                        item.hidden || item.separatorItem))
        return;
    PearsNSMenuState *state = pears_menu_state(self, YES);
    NSMenuItem *previousItem = state.highlightedItem;
    if (previousItem == item)
        return;

    // Highlight transitions invalidate delayed submenu opens. If a submenu
    // was already opened from the old row, dismiss it before selecting a new
    // row (or clearing the selection).
    [state.submenuTimer invalidate];
    state.submenuTimer = nil;
    state.pendingSubmenuItem = nil;
    NSMenu *previousSubmenu = previousItem.submenu;
    if (previousSubmenu != nil && pears_menu_state(previousSubmenu, NO).tracking)
        pears_menu_close_tracking(previousSubmenu);
    state.highlightedItem = item;
    id<NSMenuDelegate> delegate = self.delegate;
    SEL highlightSelector = @selector(menu:willHighlightItem:);
    if ([delegate respondsToSelector:highlightSelector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            delegate, highlightSelector, self, item);
    id trackingView = state.trackingView;
    if ([trackingView respondsToSelector:@selector(setNeedsDisplay:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(trackingView,
            @selector(setNeedsDisplay:), YES);
}

- (BOOL)popUpMenuPositioningItem:(NSMenuItem *)item
                      atLocation:(NSPoint)location
                          inView:(id)view
{
    (void)view;
    [self update];
    if (item != nil && ([self indexOfItem:item] < 0 || !item.enabled ||
                        item.hidden || item.separatorItem))
        return NO;
    PearsNSMenuState *state = pears_menu_state(self, YES);
    pears_menu_close_tracking(self);
    if (self.numberOfItems == 0)
        return NO;

    CGFloat width = self.size.width;
    PearsNSMenuTrackingView *trackingView =
        [[PearsNSMenuTrackingView alloc] initWithMenu:self width:width];
    if (trackingView == nil || trackingView.rowItems.count == 0)
        return NO;
    NSRect menuRect = trackingView.frame;
    NSPoint screenLocation = location;
    NSWindow *anchorWindow = [view isKindOfClass:[NSView class]]
        ? [(NSView *)view window] : nil;
    if (anchorWindow != nil) {
        NSPoint windowPoint = [(NSView *)view convertPoint:location toView:nil];
        screenLocation = [anchorWindow convertPointToScreen:windowPoint];
    }
    NSPoint origin = NSMakePoint(screenLocation.x,
                                 screenLocation.y - menuRect.size.height);
    if (item != nil) {
        NSUInteger selectedIndex =
            [trackingView.rowItems indexOfObjectIdenticalTo:item];
        if (selectedIndex != NSNotFound) {
            NSRect selectedRow =
                [trackingView.rowFrames[selectedIndex] rectValue];
            CGFloat selectedRowCenterY = NSMidY(selectedRow);
            origin.y = screenLocation.y - menuRect.size.height +
                       selectedRowCenterY;
        }
    }
    // Prefer the display containing the anchor, not the main display. Popup
    // coordinates are global and can originate from a window on any screen.
    NSScreen *screen = anchorWindow.screen;
    if (screen == nil) {
        CGFloat nearestDistance = INFINITY;
        for (NSScreen *candidate in [NSScreen screens]) {
            NSRect frame = candidate.visibleFrame;
            CGFloat dx = screenLocation.x < NSMinX(frame) ?
                NSMinX(frame) - screenLocation.x :
                (screenLocation.x > NSMaxX(frame) ?
                    screenLocation.x - NSMaxX(frame) : 0.0);
            CGFloat dy = screenLocation.y < NSMinY(frame) ?
                NSMinY(frame) - screenLocation.y :
                (screenLocation.y > NSMaxY(frame) ?
                    screenLocation.y - NSMaxY(frame) : 0.0);
            CGFloat distance = dx * dx + dy * dy;
            if (distance < nearestDistance) {
                nearestDistance = distance;
                screen = candidate;
            }
        }
    }
    screen = screen ?: [NSScreen mainScreen];
    if (screen != nil) {
        NSRect visibleFrame = screen.visibleFrame;
        CGFloat viewportHeight = MIN(menuRect.size.height, visibleFrame.size.height);
        [trackingView setViewportHeight:viewportHeight];
        menuRect.size.height = viewportHeight;
        if (item != nil) {
            NSRect selectedRow = [trackingView visibleFrameForItem:item];
            if (NSMinY(selectedRow) < 0.0)
                [trackingView scrollBy:NSMinY(selectedRow)];
            else if (NSMaxY(selectedRow) > viewportHeight)
                [trackingView scrollBy:NSMaxY(selectedRow) - viewportHeight];
        }
        if (origin.x + menuRect.size.width > NSMaxX(visibleFrame))
            origin.x = NSMaxX(visibleFrame) - menuRect.size.width;
        if (origin.x < visibleFrame.origin.x)
            origin.x = visibleFrame.origin.x;
        if (origin.y < visibleFrame.origin.y)
            origin.y = screenLocation.y;
        if (origin.y + menuRect.size.height > NSMaxY(visibleFrame))
            origin.y = NSMaxY(visibleFrame) - menuRect.size.height;
    }
    NSWindow *window = [[NSWindow alloc] initWithContentRect:
        NSMakeRect(origin.x, origin.y, menuRect.size.width, menuRect.size.height)
        styleMask:0 backing:2 defer:NO];
    if (window == nil)
        return NO;
    window.contentView = trackingView;
    (void)[window makeFirstResponder:trackingView];
    state.trackingWindow = window;
    state.trackingView = trackingView;
    state.previousKeyWindow = NSApp.keyWindow;
    state.popupOwner = objc_getAssociatedObject(self, &PopupTrackingOwnerKey);
    state.trackingLocation = location;
    [self highlightItem:item];
    state.tracking = YES;
    [window makeKeyAndOrderFront:nil];
    if (!window.isVisible) {
        pears_menu_close_tracking(self);
        return NO;
    }
    id<NSMenuDelegate> delegate = self.delegate;
    SEL willOpenSelector = @selector(menuWillOpen:);
    if ([delegate respondsToSelector:willOpenSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, willOpenSelector, self);
    [trackingView setNeedsDisplay:YES];
    return YES;
}

- (void)cancelTracking
{
    pears_menu_close_tracking(self);
}

- (BOOL)performKeyEquivalent:(id)event
{
    NSString *characters = nil;
    unsigned long long modifiers = 0;
    BOOL requiresModifierMatch = NO;
    if (!pears_menu_key_equivalent_input(event, &characters, &modifiers,
                                         &requiresModifierMatch))
        return NO;
    // Preserve menu order as the stable tie-breaker: a disabled/non-dispatching
    // duplicate cannot shadow a later live command, while an executable match
    // wins before submenu traversal or the delegate.
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        unsigned long long required = item.keyEquivalentModifierMask &
            NSEventModifierFlagDeviceIndependentFlagsMask;
        unsigned long long actual = modifiers &
            NSEventModifierFlagDeviceIndependentFlagsMask;
        if (item.enabled && !item.separatorItem &&
            (!item.hidden || item.allowsKeyEquivalentWhenHidden) &&
            (!item.alternate || required == actual) &&
            pears_menu_key_equivalent_matches(item.keyEquivalent, characters) &&
            (!requiresModifierMatch || required == actual) &&
            item.action != NULL) {
            if (pears_menu_perform_action(
                    self, item,
                    item.hidden && item.allowsKeyEquivalentWhenHidden))
                return YES;
        }
    }
    // Tahoe's key-equivalent path searches menu items before falling through
    // to the delegate. A submenu is part of that search surface, even when it
    // is not currently tracking. Skip stale/disabled submenu entries here;
    // the child performs the same live enabled/visibility checks itself.
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        NSMenu *submenu = item.submenu;
        if (!item.enabled || item.hidden || submenu == nil || submenu == self)
            continue;
        PearsNSMenuState *submenuState = pears_menu_state(submenu, YES);
        // Malformed submenu graphs can contain cycles. Bound the recursive
        // search while still permitting realistically deep menu hierarchies.
        if (submenuState.keyEquivalentSearchDepth >= 64)
            continue;
        submenuState.keyEquivalentSearchDepth++;
        BOOL handled = NO;
        @try {
            handled = [submenu performKeyEquivalent:event];
        } @finally {
            submenuState.keyEquivalentSearchDepth--;
        }
        if (handled)
            return YES;
    }
    id<NSMenuDelegate> delegate = self.delegate;
    SEL delegateSelector = @selector(menuHasKeyEquivalent:forEvent:target:action:);
    if ([delegate respondsToSelector:delegateSelector]) {
        id target = nil;
        SEL action = NULL;
        signed char handled = ((signed char (*)(id, SEL, id, id, id *, SEL *))
                               objc_msgSend)(delegate, delegateSelector,
                                             characters, event, &target, &action);
        if (handled && target != nil && action != NULL &&
            [target respondsToSelector:action]) {
            ((void (*)(id, SEL, id))objc_msgSend)(target, action, event);
            return YES;
        }
    }
    return NO;
}

- (void)update
{
    PearsNSMenuState *state = pears_menu_state(self, YES);
    // Delegate callbacks may synchronously call update again. Treat one
    // update pass per menu as active across callbacks and submenu traversal.
    if (state.updateRecursionDepth != 0)
        return;
    state.updateRecursionDepth = 1;
    @try {
    id<NSMenuDelegate> delegate = self.delegate;
    SEL needsUpdateSelector = @selector(menuNeedsUpdate:);
    if ([delegate respondsToSelector:needsUpdateSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, needsUpdateSelector, self);

    // NSApplication owns the window-menu policy. Ask it to refresh only when
    // this is its current windows menu; the call is guarded for compatible
    // application implementations and recursion is blocked by update state.
    SEL windowsMenuSelector = @selector(windowsMenu);
    SEL updateWindowsSelector = @selector(updateWindowsItem);
    if (NSApp != nil && [NSApp respondsToSelector:windowsMenuSelector] &&
        ((id (*)(id, SEL))objc_msgSend)(NSApp, windowsMenuSelector) == self) {
        pears_menu_update_windows(self, NSApp);
        if ([NSApp respondsToSelector:updateWindowsSelector])
            ((void (*)(id, SEL))objc_msgSend)(NSApp, updateWindowsSelector);
    }

    // The document controller owns URL validation and the Open Recent action.
    // Restrict its destructive population callback to the conventional menu
    // title so ordinary application menus remain delegate-controlled.
    if ([_title caseInsensitiveCompare:@"Open Recent"] == NSOrderedSame) {
        SEL sharedControllerSelector = @selector(sharedDocumentController);
        Class controllerClass = NSClassFromString(@"NSDocumentController");
        SEL populateSelector = @selector(populateOpenRecentMenu:);
        if (controllerClass != Nil &&
            [controllerClass respondsToSelector:sharedControllerSelector]) {
            id controller = ((id (*)(id, SEL))objc_msgSend)(
                controllerClass, sharedControllerSelector);
            if ([controller respondsToSelector:populateSelector])
                ((void (*)(id, SEL, id))objc_msgSend)(
                    controller, populateSelector, self);
        }
    }

    // TODO: Populate this menu from the registered Services catalog after the
    // requestor type-qualification pipeline is exposed.

    // `numberOfItemsInMenu:` is a delegate-owned count contract: reconcile
    // the local item list to that count before updating its live entries.
    SEL countSelector = @selector(numberOfItemsInMenu:);
    if ([delegate respondsToSelector:countSelector]) {
        NSInteger requestedCount = ((NSInteger (*)(id, SEL, id))objc_msgSend)(
            delegate, countSelector, self);
        if (requestedCount < 0)
            requestedCount = 0;
        NSUInteger targetCount = (NSUInteger)requestedCount;
        while ([_itemArray count] > targetCount)
            [self removeItemAtIndex:(NSInteger)[_itemArray count] - 1];
        while ([_itemArray count] < targetCount) {
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@""
                action:NULL keyEquivalent:@""];
            [self addItem:item];
        }
    }

    NSArray *items = [_itemArray copy];
    SEL updateItemSelector =
        @selector(menu:updateItem:atIndex:shouldCancel:);
    SEL validateItemSelector = @selector(validateMenuItem:);
    for (NSUInteger snapshotIndex = 0; snapshotIndex < [items count];
         snapshotIndex++) {
        NSMenuItem *item = [items objectAtIndex:snapshotIndex];
        NSInteger index = [self indexOfItem:item];
        if (index < 0)
            continue;
        signed char shouldCancel = 0;
        if ([delegate respondsToSelector:updateItemSelector]) {
            shouldCancel = ((signed char (*)(id, SEL, id, id,
                                              NSInteger, signed char))
                objc_msgSend)(delegate, updateItemSelector, self, item, index, 0);
            if (shouldCancel)
                break;
        }
        // Delegate code may remove or reparent this snapshot item. Do not
        // apply this menu's automatic enablement policy to a detached item.
        if ([self indexOfItem:item] < 0)
            continue;
        if (item.hidden)
            continue;
        if (self.autoenablesItems && item.action != NULL) {
            PearsNSMenuState *state = pears_menu_state(self, NO);
            id target = item.target ?: pears_menu_action_target(
                item.action, state.previousKeyWindow);
            SEL validateUserInterfaceItemSelector =
                @selector(validateUserInterfaceItem:);
            if ([target respondsToSelector:validateItemSelector]) {
                BOOL enabled = ((BOOL (*)(id, SEL, id))objc_msgSend)(
                    target, validateItemSelector, item);
                [item setEnabled:enabled];
            } else if ([target respondsToSelector:
                        validateUserInterfaceItemSelector]) {
                BOOL enabled = ((BOOL (*)(id, SEL, id))objc_msgSend)(
                    target, validateUserInterfaceItemSelector, item);
                [item setEnabled:enabled];
            } else {
                [item setEnabled:[target respondsToSelector:item.action]];
            }
        }
    }

    // Menu enablement is a tree operation: submenu items participate in the
    // same refresh as their parent. Keep the guard per-menu so malformed
    // submenu cycles cannot recurse indefinitely, without changing Tahoe's
    // fixed NSMenu ivar layout.
    for (NSMenuItem *item in items) {
        if ([self indexOfItem:item] < 0)
            continue;
        NSMenu *submenu = item.submenu;
        if (submenu != nil && submenu != self)
            [submenu update];
    }
    } @finally {
        state.updateRecursionDepth = 0;
    }
    // Validation can change whether the active row is actionable. Reconcile
    // the highlight only after delegate mutations and enablement have settled.
    NSMenuItem *highlighted = state.highlightedItem;
    if (highlighted != nil && ([self indexOfItem:highlighted] < 0 ||
        !highlighted.enabled || highlighted.hidden || highlighted.separatorItem))
        [self highlightItem:nil];
    pears_menu_refresh_tracking_rows(self);
}

- (void)removeAllItems
{
    // Close an open child before detaching the rows that identify its owner.
    if (self.highlightedItem != nil)
        [self highlightItem:nil];
    for (NSMenuItem *item in _itemArray) {
        if (item.menu == self)
            [item setMenu:nil];
    }
    [_itemArray removeAllObjects];
    pears_menu_refresh_tracking_rows(self);
}

@end
