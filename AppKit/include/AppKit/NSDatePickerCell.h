// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSCalendar.h>
#import <Foundation/NSLocale.h>
#import <Foundation/NSTimeZone.h>

@class NSColor, NSTextFieldCell;

typedef NS_OPTIONS(NSUInteger, NSDatePickerElementFlags) {
    NSHourMinuteDatePickerElementFlag = 0x000c,
    NSHourMinuteSecondDatePickerElementFlag = 0x000e,
    NSTimeZoneDatePickerElementFlag = 0x0010,
    NSYearMonthDatePickerElementFlag = 0x00c0,
    NSYearMonthDayDatePickerElementFlag = 0x00e0,
    NSEraDatePickerElementFlag = 0x0100
};

typedef NS_ENUM(NSUInteger, NSDatePickerStyle) {
    NSTextFieldAndStepperDatePickerStyle = 0,
    NSClockAndCalendarDatePickerStyle = 1,
    NSTextFieldDatePickerStyle = 2
};

typedef NS_ENUM(NSUInteger, NSDatePickerMode) {
    NSSingleDateMode = 0,
    NSRangeDateMode = 1
};

@protocol NSDatePickerCellDelegate <NSObject>
@optional
- (void)datePickerCell:(id)cell validateProposedDateValue:(NSDate **)dateValue
          timeInterval:(NSTimeInterval *)timeInterval;
- (void)datePickerCell:(id)cell didChangeToDate:(NSDate *)date;
@end

@interface NSDatePickerCell : NSActionCell {
@private
    double _timeInterval;
    NSDate *_minDate;
    NSDate *_maxDate;
    struct __dateCellFlags {
        unsigned int elements : 16;
        unsigned int controlStyle : 3;
        unsigned int controlMode : 2;
        unsigned int trackingHand : 2;
        unsigned int reserved2 : 4;
        unsigned int drawsBackground : 1;
        unsigned int digitsEntered : 2;
        unsigned int forcesLeadingZeroes : 1;
        unsigned int wrapsDateComponentArithmetic : 1;
    } _dcFlags;
    __weak id<NSDatePickerCellDelegate> _delegate;
    NSCalendar *_calendar;
    NSLocale *_locale;
    NSTimeZone *_timeZone;
    NSColor *_backgroundColor;
    NSColor *_textColor;
    NSTextFieldCell *_textField;
    signed char _useCurrentDateDuringDecoding;
    signed char _force24Hr;
    signed char _mouseInside;
    int _indexOfSelectedSubfield;
    id _reserved1;
    id _reserved2;
    id _reserved3;
    id _reserved4;
}

- (instancetype)initTextCell:(NSString *)string;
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
@property (nonatomic, weak) id<NSDatePickerCellDelegate> delegate;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (BOOL)keyDown:(id)event inRect:(NSRect)rect ofView:(id)view;
- (BOOL)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view
      untilMouseUp:(BOOL)untilMouseUp;
- (id)accessibilityValue;
- (id)accessibilityRole;
@end
