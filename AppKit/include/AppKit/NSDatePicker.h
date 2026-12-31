// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSDatePickerCell.h>

@class _NSDatePickerCalendarOverlay;

@interface NSDatePicker : NSControl {
@private
    signed char _isShowingCalendarOverlay;
    signed char _isInOverlay;
    signed char _presentsCalendarOverlay;
    _NSDatePickerCalendarOverlay *_calendarOverlay;
}

- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) NSDatePickerStyle datePickerStyle;
@property (nonatomic) NSDatePickerMode datePickerMode;
@property (nonatomic) NSDatePickerElementFlags datePickerElements;
@property (nonatomic, copy) NSDate *dateValue;
@property (nonatomic) NSTimeInterval timeInterval;
@property (nonatomic, copy) NSDate *minDate;
@property (nonatomic, copy) NSDate *maxDate;
@property (nonatomic, copy) NSCalendar *calendar;
@property (nonatomic, copy) NSLocale *locale;
@property (nonatomic, copy) NSTimeZone *timeZone;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, copy) NSColor *textColor;
@property (nonatomic) BOOL drawsBackground;
@property (nonatomic, getter=isBezeled) BOOL bezeled;
@property (nonatomic, getter=isBordered) BOOL bordered;
@property (nonatomic) BOOL presentsCalendarOverlay;
@property (nonatomic, weak) id<NSDatePickerCellDelegate> delegate;
- (BOOL)acceptsFirstResponder;
- (void)keyDown:(id)event;
- (void)mouseDown:(id)event;
- (id)accessibilityValue;
- (id)accessibilityRole;
@end
