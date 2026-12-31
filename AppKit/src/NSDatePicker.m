// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePicker.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSDatePickerCalendarOverlay.h>
#import <Foundation/NSDate.h>
static NSDatePickerCell *NSDatePickerCellForPicker(NSDatePicker *picker)
{
    id cell = [picker cell];
    if ([cell isKindOfClass:[NSDatePickerCell class]])
        return cell;
    NSDatePickerCell *dateCell = [[NSDatePickerCell alloc] init];
    [picker setCell:dateCell];
    return dateCell;
}

@implementation NSDatePicker

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        NSDatePickerCell *cell = [[NSDatePickerCell alloc] init];
        [self setCell:cell];
    }
    return self;
}

- (NSDatePickerStyle)datePickerStyle
{
    return NSDatePickerCellForPicker(self).datePickerStyle;
}
- (void)setDatePickerStyle:(NSDatePickerStyle)style
{
    NSDatePickerCellForPicker(self).datePickerStyle = style;
    [self invalidateIntrinsicContentSize];
    [self setNeedsDisplay:YES];
}
- (NSDatePickerMode)datePickerMode
{
    return NSDatePickerCellForPicker(self).datePickerMode;
}
- (void)setDatePickerMode:(NSDatePickerMode)mode
{
    NSDatePickerCellForPicker(self).datePickerMode = mode;
    [self setNeedsDisplay:YES];
}
- (NSDatePickerElementFlags)datePickerElements
{
    return NSDatePickerCellForPicker(self).datePickerElements;
}
- (void)setDatePickerElements:(NSDatePickerElementFlags)elements
{
    NSDatePickerCellForPicker(self).datePickerElements = elements;
    [self invalidateIntrinsicContentSize];
    [self setNeedsDisplay:YES];
}
- (NSDate *)dateValue { return NSDatePickerCellForPicker(self).dateValue; }
- (void)setDateValue:(NSDate *)date
{
    NSDatePickerCellForPicker(self).dateValue = date;
    [self setNeedsDisplay:YES];
}
- (NSTimeInterval)timeInterval
{
    return NSDatePickerCellForPicker(self).timeInterval;
}
- (void)setTimeInterval:(NSTimeInterval)interval
{
    NSDatePickerCellForPicker(self).timeInterval = interval;
    [self setNeedsDisplay:YES];
}
- (NSDate *)minDate { return NSDatePickerCellForPicker(self).minDate; }
- (void)setMinDate:(NSDate *)date
{
    NSDatePickerCellForPicker(self).minDate = date;
    [self setNeedsDisplay:YES];
}
- (NSDate *)maxDate { return NSDatePickerCellForPicker(self).maxDate; }
- (void)setMaxDate:(NSDate *)date
{
    NSDatePickerCellForPicker(self).maxDate = date;
    [self setNeedsDisplay:YES];
}
- (NSCalendar *)calendar { return NSDatePickerCellForPicker(self).calendar; }
- (void)setCalendar:(NSCalendar *)calendar
{
    NSDatePickerCellForPicker(self).calendar = calendar;
    [self setNeedsDisplay:YES];
}
- (NSLocale *)locale { return NSDatePickerCellForPicker(self).locale; }
- (void)setLocale:(NSLocale *)locale
{
    NSDatePickerCellForPicker(self).locale = locale;
    [self setNeedsDisplay:YES];
}
- (NSTimeZone *)timeZone { return NSDatePickerCellForPicker(self).timeZone; }
- (void)setTimeZone:(NSTimeZone *)zone
{
    NSDatePickerCellForPicker(self).timeZone = zone;
    [self setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor
{
    return NSDatePickerCellForPicker(self).backgroundColor;
}
- (void)setBackgroundColor:(NSColor *)color
{
    NSDatePickerCellForPicker(self).backgroundColor = color;
    [self setNeedsDisplay:YES];
}
- (NSColor *)textColor { return NSDatePickerCellForPicker(self).textColor; }
- (void)setTextColor:(NSColor *)color
{
    NSDatePickerCellForPicker(self).textColor = color;
    [self setNeedsDisplay:YES];
}
- (BOOL)drawsBackground
{
    return NSDatePickerCellForPicker(self).drawsBackground;
}
- (void)setDrawsBackground:(BOOL)draw
{
    NSDatePickerCellForPicker(self).drawsBackground = draw;
    [self setNeedsDisplay:YES];
}
- (BOOL)isBezeled { return [NSDatePickerCellForPicker(self) isBezeled]; }
- (void)setBezeled:(BOOL)value
{
    [NSDatePickerCellForPicker(self) setBezeled:value];
    [self setNeedsDisplay:YES];
}
- (BOOL)isBordered { return [NSDatePickerCellForPicker(self) isBordered]; }
- (void)setBordered:(BOOL)value
{
    [NSDatePickerCellForPicker(self) setBordered:value];
    [self setNeedsDisplay:YES];
}
- (id<NSDatePickerCellDelegate>)delegate
{
    return NSDatePickerCellForPicker(self).delegate;
}
- (void)setDelegate:(id<NSDatePickerCellDelegate>)delegate
{
    NSDatePickerCellForPicker(self).delegate = delegate;
}
- (BOOL)presentsCalendarOverlay
{
    return _presentsCalendarOverlay != 0;
}
- (void)setPresentsCalendarOverlay:(BOOL)presents
{
    if (_presentsCalendarOverlay == (presents ? 1 : 0))
        return;
    _presentsCalendarOverlay = presents ? 1 : 0;
    if (!presents) {
        [_calendarOverlay close];
        _calendarOverlay = nil;
        _isShowingCalendarOverlay = 0;
        return;
    }
    if (_isInOverlay || !self.isEnabled || self.window == nil)
        return;
    _calendarOverlay = [[_NSDatePickerCalendarOverlay alloc] init];
    [_calendarOverlay _configureWithSourceDatePicker:self sourceWindow:self.window];
    NSRect sourceFrame = [self.window convertRectToScreen:
        [self convertRect:self.bounds toView:nil]];
    NSDatePickerCell *cell = NSDatePickerCellForPicker(self);
    [_calendarOverlay _showOverlayWithSourceSubfieldsFrame:sourceFrame
        elementFlags:self.datePickerElements locale:self.locale calendar:self.calendar
        timeZone:self.timeZone font:cell.font sourceWindow:self.window
        minDate:self.minDate maxDate:self.maxDate];
    _isShowingCalendarOverlay = 1;
}

- (BOOL)acceptsFirstResponder
{
    return self.isEnabled;
}

- (void)keyDown:(id)event
{
    NSDatePickerCell *cell = NSDatePickerCellForPicker(self);
    if (cell != nil && [cell keyDown:event inRect:self.bounds ofView:self])
        [self sendAction:self.action to:self.target];
    else
        [super keyDown:event];
}

- (void)mouseDown:(id)event
{
    NSDatePickerCell *cell = NSDatePickerCellForPicker(self);
    if (cell != nil &&
        [cell trackMouse:event inRect:self.bounds ofView:self untilMouseUp:YES])
        [self sendAction:self.action to:self.target];
}

- (NSSize)intrinsicContentSize
{
    NSDatePickerStyle style = self.datePickerStyle;
    if (style == NSClockAndCalendarDatePickerStyle)
        return NSMakeSize(260.0, 220.0);
    return NSMakeSize(style == NSTextFieldAndStepperDatePickerStyle ? 150.0 : 120.0,
                      24.0);
}

- (id)accessibilityValue { return self.dateValue; }
- (id)accessibilityRole { return @"AXDateField"; }
- (BOOL)isOpaque
{
    return self.drawsBackground && self.backgroundColor != nil;
}

- (void)dealloc
{
    _calendarOverlay = nil;
}

@end
