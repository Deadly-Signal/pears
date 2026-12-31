// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePickerCalendarOverlay.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSDatePicker.h>
#import <AppKit/NSDatePickerCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSVisualEffectView.h>
#import <math.h>

@interface NSDatePickerCell (NSDatePickerOverlaySelection)
- (int)_selectedSubfieldElement;
- (BOOL)_selectSubfieldWithElement:(int)element;
@end

@interface NSObject (NSDatePickerOverlayPanelPrivate)
- (void)_setPanelDelegate:(id)delegate;
@end

@interface NSWindow (NSDatePickerOverlayChildWindow)
- (void)addChildWindow:(NSWindow *)child ordered:(long long)ordering;
- (void)removeChildWindow:(NSWindow *)child;
@end

@implementation _NSDatePickerCalendarOverlay
@synthesize _delegate = _delegate;
@synthesize _visualEffectView = _visualEffectView;
@synthesize _textDatePicker = _textDatePicker;
@synthesize _calendarDatePicker = _calendarDatePicker;
@synthesize _sourceDatePicker = _sourceDatePicker;
@synthesize _overlayPanel = _overlayPanel;
@synthesize _maskPath = _maskPath;
- (NSDate *)_dateValue { return _dateValue; }
- (void)_setDateValue:(NSDate *)value
{
    _dateValue = value;
    _textDatePicker.dateValue = value;
    _calendarDatePicker.dateValue = value;
}
- (void)close
{
    NSWindow *panel = (NSWindow *)_overlayPanel;
    [panel orderOut:nil];
    NSWindow *parent = [panel parentWindow];
    if (parent != nil &&
        [parent respondsToSelector:@selector(removeChildWindow:)])
        [parent removeChildWindow:panel];
    _overlayPanel = nil;
}
- (void)_arrangePickersForRTL:(BOOL)rtl presentingUpward:(BOOL)upward
{
    if (_textDatePicker == nil || _calendarDatePicker == nil)
        return;
    NSSize textSize = _textDatePicker.frame.size;
    NSSize calendarSize = _calendarDatePicker.frame.size;
    CGFloat gap = 4.0;
    CGFloat textY = upward ? calendarSize.height + gap : 0.0;
    CGFloat calendarY = upward ? 0.0 : textSize.height + gap;
    CGFloat textX = rtl ? calendarSize.width - textSize.width : 0.0;
    CGFloat calendarX = rtl ? 0.0 : calendarSize.width - calendarSize.width;
    [_textDatePicker setFrameOrigin:NSMakePoint(textX, textY)];
    [_calendarDatePicker setFrameOrigin:NSMakePoint(calendarX, calendarY)];
    [_visualEffectView setFrameSize:NSMakeSize(MAX(textSize.width, calendarSize.width),
                                               textSize.height + calendarSize.height + gap)];
}
- (void)_configureWithSourceDatePicker:(NSDatePicker *)picker sourceWindow:(id)window
{
    _sourceDatePicker = picker;
    _dateValue = picker.dateValue;
    if (_overlayPanel != nil && [window isKindOfClass:[NSWindow class]] &&
        [(NSWindow *)window respondsToSelector:@selector(addChildWindow:ordered:)])
        [(NSWindow *)window addChildWindow:(NSWindow *)_overlayPanel ordered:1];
    // TODO: Preserve source-window attachment when the window-server bridge
    // does not implement NSWindow child-window ordering.
}
- (NSUInteger)_datePickerElements { return _sourceDatePicker.datePickerElements; }
- (void)_datePickerPanelShouldClose:(id)panel { (void)panel; [self close]; }
- (BOOL)_eventLocationIsContainedInMask:(id)event
{
    if (_maskPath == nil || ![event respondsToSelector:@selector(locationInWindow)])
        return NO;
    NSPoint point = [event locationInWindow];
    NSWindow *eventWindow = [event respondsToSelector:@selector(window)] ? [event window] : nil;
    if (eventWindow != nil)
        point = [(NSWindow *)_overlayPanel convertPointFromScreen:
            [eventWindow convertPointToScreen:point]];
    return [_maskPath containsPoint:point];
}
- (NSBezierPath *)_maskPathForRTL:(BOOL)rtl presentingUpward:(BOOL)upward
{
    NSRect bounds = _visualEffectView != nil ? _visualEffectView.bounds :
        (_overlayPanel != nil ? NSMakeRect(0, 0, ((NSWindow *)_overlayPanel).frame.size.width,
                                               ((NSWindow *)_overlayPanel).frame.size.height) : NSZeroRect);
    if (NSIsEmptyRect(bounds))
        return nil;
    CGFloat radius = MIN(12.0, MIN(bounds.size.width, bounds.size.height) / 2.0);
    NSBezierPath *path = [NSBezierPath bezierPath];
    CGFloat top = NSMaxY(bounds), bottom = NSMinY(bounds);
    CGFloat notchHalfWidth = MIN(10.0, MAX(0.0, (bounds.size.width - radius * 2.0) / 4.0));
    CGFloat notchDepth = MIN(8.0, bounds.size.height / 8.0);
    CGFloat notchX = rtl ? NSMaxX(bounds) - radius * 2.0
                         : NSMinX(bounds) + radius * 2.0;
    CGFloat lowerNotch = notchX - notchHalfWidth;
    CGFloat upperNotch = notchX + notchHalfWidth;
    [path moveToPoint:NSMakePoint(NSMinX(bounds) + radius, bottom)];
    if (upward && notchHalfWidth > 0.0) {
        [path lineToPoint:NSMakePoint(lowerNotch, bottom)];
        [path lineToPoint:NSMakePoint(notchX, bottom - notchDepth)];
        [path lineToPoint:NSMakePoint(upperNotch, bottom)];
    }
    [path lineToPoint:NSMakePoint(NSMaxX(bounds) - radius, bottom)];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(NSMaxX(bounds) - radius,
        bottom + radius) radius:radius startAngle:270 endAngle:0 clockwise:NO];
    [path lineToPoint:NSMakePoint(NSMaxX(bounds), top - radius)];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(NSMaxX(bounds) - radius,
        top - radius) radius:radius startAngle:0 endAngle:90 clockwise:NO];
    if (!upward && notchHalfWidth > 0.0) {
        [path lineToPoint:NSMakePoint(upperNotch, top)];
        [path lineToPoint:NSMakePoint(notchX, top + notchDepth)];
        [path lineToPoint:NSMakePoint(lowerNotch, top)];
    }
    [path lineToPoint:NSMakePoint(NSMinX(bounds) + radius, top)];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(NSMinX(bounds) + radius,
        top - radius) radius:radius startAngle:90 endAngle:180 clockwise:NO];
    [path lineToPoint:NSMakePoint(NSMinX(bounds), bottom + radius)];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(NSMinX(bounds) + radius,
        bottom + radius) radius:radius startAngle:180 endAngle:270 clockwise:NO];
    [path closePath];
    return path;
}
- (void)_positionOverlayPanelOverSourceDatePicker
{
    if (_overlayPanel == nil || _sourceDatePicker == nil)
        return;
    NSWindow *sourceWindow = _sourceDatePicker.window;
    NSRect sourceRect = _sourceDatePicker.bounds;
    if (sourceWindow != nil)
        sourceRect = [sourceWindow convertRectToScreen:
            [_sourceDatePicker convertRect:sourceRect toView:nil]];
    [self _positionOverlayWithSourceSubfieldsFrame:sourceRect
        isRTL:_sourceDatePicker.userInterfaceLayoutDirection == 1];
}
- (void)_positionOverlayWithSourceSubfieldsFrame:(NSRect)frame isRTL:(BOOL)rtl
{
    if (_overlayPanel == nil)
        return;
    NSSize size = ((NSWindow *)_overlayPanel).frame.size;
    NSScreen *screen = _sourceDatePicker.window.screen ?: [NSScreen mainScreen];
    NSRect visible = screen != nil ? screen.visibleFrame : frame;
    CGFloat below = NSMinY(frame) - NSMinY(visible);
    CGFloat above = NSMaxY(visible) - NSMaxY(frame);
    BOOL upward = below < size.height && above > below;
    CGFloat x = MIN(MAX(NSMinX(frame), NSMinX(visible)),
                    MAX(NSMinX(visible), NSMaxX(visible) - size.width));
    CGFloat y = upward ? NSMaxY(frame) - size.height : NSMinY(frame) - size.height;
    y = MIN(MAX(y, NSMinY(visible)), MAX(NSMinY(visible), NSMaxY(visible) - size.height));
    [(NSWindow *)_overlayPanel setFrame:NSMakeRect(x, y, size.width, size.height) display:YES];
    [self _arrangePickersForRTL:rtl presentingUpward:upward];
    [self applyWindowMaskImagePresentingUpward:upward];
}
- (void)_selectNextKeyViewHidingPanel:(id)panel
{
    [self close];
    [panel selectNextKeyView:nil];
}
- (void)_selectPreviousKeyViewHidingPanel:(id)panel
{
    [self close];
    [panel selectPreviousKeyView:nil];
}
- (int)_selectedSubfieldElement
{
    id cell = [_sourceDatePicker respondsToSelector:@selector(cell)] ? [_sourceDatePicker cell] : nil;
    if ([cell respondsToSelector:@selector(_selectedSubfieldElement)])
        return [(NSDatePickerCell *)cell _selectedSubfieldElement];
    return 0;
}
- (void)_setDatePickerElements:(NSUInteger)elements
{
    _textDatePicker.datePickerElements = elements;
    _calendarDatePicker.datePickerElements = elements;
}
- (void)_setSelectedSubfieldElement:(int)element
{
    id cell = [_textDatePicker respondsToSelector:@selector(cell)] ? [_textDatePicker cell] : nil;
    if ([cell respondsToSelector:@selector(_selectSubfieldWithElement:)])
        [(NSDatePickerCell *)cell _selectSubfieldWithElement:element];
}
- (void)_setUpPanelWithSourceWindow:(id)window
{
    if (_overlayPanel != nil)
        return;
    Class panelClass = NSClassFromString(@"_NSDatePickerOverlayPanel") ?: [NSPanel class];
    _overlayPanel = (id)[[panelClass alloc] initWithContentRect:NSMakeRect(0, 0, 1, 1)
        styleMask:NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    NSPanel *panel = (NSPanel *)_overlayPanel;
    if ([panel respondsToSelector:@selector(_setPanelDelegate:)])
        [(id)panel _setPanelDelegate:self];
    else
        panel.delegate = self;
    panel.floatingPanel = YES;
    panel.becomesKeyOnlyIfNeeded = YES;
    panel.worksWhenModal = YES;
    panel.titleVisibility = NSWindowTitleHidden;
    if ([window isKindOfClass:[NSWindow class]] &&
        [(NSWindow *)window respondsToSelector:@selector(addChildWindow:ordered:)])
        [(NSWindow *)window addChildWindow:panel ordered:1];
    // TODO: Preserve panel stacking with the source window when child-window
    // ordering is unavailable in the window-server bridge.
    _visualEffectView = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, 1, 1)];
    _visualEffectView.material = NSVisualEffectMaterialPopover;
    _visualEffectView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    _visualEffectView.state = NSVisualEffectStateActive;
    panel.contentView = _visualEffectView;
}
- (void)_showOverlayWithSourceSubfieldsFrame:(NSRect)frame elementFlags:(NSUInteger)flags
 locale:(id)locale calendar:(id)calendar timeZone:(id)zone font:(id)font sourceWindow:(id)window
{
    [self _showOverlayWithSourceSubfieldsFrame:frame elementFlags:flags locale:locale
        calendar:calendar timeZone:zone font:font sourceWindow:window minDate:nil maxDate:nil];
}
- (void)_showOverlayWithSourceSubfieldsFrame:(NSRect)frame elementFlags:(NSUInteger)flags
 locale:(id)locale calendar:(id)calendar timeZone:(id)zone font:(id)font sourceWindow:(id)window
 minDate:(NSDate *)minimum maxDate:(NSDate *)maximum
{
    [self _setUpPanelWithSourceWindow:window];
    _textDatePicker = [[NSDatePicker alloc] initWithFrame:NSZeroRect];
    _calendarDatePicker = [[NSDatePicker alloc] initWithFrame:NSZeroRect];
    for (NSDatePicker *picker in @[_textDatePicker, _calendarDatePicker]) {
        picker.datePickerStyle = NSClockAndCalendarDatePickerStyle;
        picker.datePickerElements = (NSDatePickerElementFlags)flags;
        picker.dateValue = _dateValue ?: [NSDate date];
        picker.locale = locale;
        picker.calendar = calendar;
        picker.timeZone = zone;
        picker.minDate = minimum;
        picker.maxDate = maximum;
        if ([font isKindOfClass:NSClassFromString(@"NSFont")])
            [(NSDatePickerCell *)[picker cell] setFont:font];
        picker.presentsCalendarOverlay = NO;
    }
    _textDatePicker.datePickerStyle = NSTextFieldDatePickerStyle;
    [_visualEffectView addSubview:_textDatePicker];
    [_visualEffectView addSubview:_calendarDatePicker];
    [self _setSelectedSubfieldElement:[self _selectedSubfieldElement]];
    NSSize size = [self _sizeOverlayPickersToFit];
    [(NSWindow *)_overlayPanel setContentSize:size];
    [self _positionOverlayWithSourceSubfieldsFrame:frame
        isRTL:[_sourceDatePicker userInterfaceLayoutDirection] == 1];
    [self show];
}
- (NSSize)_sizeOverlayPickersToFit
{
    NSSize text = [_textDatePicker fittingSize];
    NSSize calendar = [_calendarDatePicker fittingSize];
    if (text.width <= 0.0 || text.height <= 0.0)
        text = _textDatePicker.frame.size;
    if (calendar.width <= 0.0 || calendar.height <= 0.0)
        calendar = _calendarDatePicker.frame.size;
    [_textDatePicker setFrameSize:text];
    [_calendarDatePicker setFrameSize:calendar];
    CGFloat gap = 4.0;
    return NSMakeSize(MAX(text.width, calendar.width),
                      text.height + calendar.height + gap);
}
- (id)_windowMaskPresentingUpward:(BOOL)upward
{
    BOOL rtl = [_sourceDatePicker userInterfaceLayoutDirection] == 1;
    _maskPath = [self _maskPathForRTL:rtl presentingUpward:upward];
    return _maskPath;
}
- (void)applyWindowMaskImagePresentingUpward:(BOOL)upward
{
    NSBezierPath *path = [self _windowMaskPresentingUpward:upward];
    if (path == nil || _visualEffectView == nil)
        return;
    NSSize size = _visualEffectView.bounds.size;
    if (size.width <= 0.0 || size.height <= 0.0)
        return;
    NSImage *image = [[NSImage alloc] initWithSize:size];
    [image lockFocus];
    [[NSColor whiteColor] setFill];
    [path fill];
    [image unlockFocus];
    _visualEffectView.maskImage = image;
}
- (void)show { [(id)_overlayPanel makeKeyAndOrderFront:nil]; }
@end
