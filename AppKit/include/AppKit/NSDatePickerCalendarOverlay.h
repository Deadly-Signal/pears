// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSObject.h>

@class NSBezierPath, NSVisualEffectView, NSDatePicker, _NSDatePickerOverlayPanel;
@protocol _NSDatePickerOverlayPanelDelegate <NSObject> @end
@protocol _NSDatePickerCalendarOverlayDelegate <NSObject> @end

@interface _NSDatePickerCalendarOverlay : NSObject <_NSDatePickerOverlayPanelDelegate> {
@private
    __weak id<_NSDatePickerCalendarOverlayDelegate> _delegate;
    NSVisualEffectView *_visualEffectView;
    NSDate *_dateValue;
    NSDatePicker *_textDatePicker;
    NSDatePicker *_calendarDatePicker;
    __weak NSDatePicker *_sourceDatePicker;
    _NSDatePickerOverlayPanel *_overlayPanel;
    NSBezierPath *_maskPath;
}
@property (retain) NSVisualEffectView *_visualEffectView;
@property (retain) NSDatePicker *_textDatePicker;
@property (retain) NSDatePicker *_calendarDatePicker;
@property (weak) NSDatePicker *_sourceDatePicker;
@property (retain) _NSDatePickerOverlayPanel *_overlayPanel;
@property (retain) NSBezierPath *_maskPath;
@property (weak) id<_NSDatePickerCalendarOverlayDelegate> _delegate;
@property (retain, setter=_setDateValue:) NSDate *_dateValue;
- (void)close;
- (void)_arrangePickersForRTL:(BOOL)rtl presentingUpward:(BOOL)upward;
- (void)_configureWithSourceDatePicker:(NSDatePicker *)picker sourceWindow:(id)window;
- (NSUInteger)_datePickerElements;
- (void)_datePickerPanelShouldClose:(id)panel;
- (BOOL)_eventLocationIsContainedInMask:(id)event;
- (NSBezierPath *)_maskPathForRTL:(BOOL)rtl presentingUpward:(BOOL)upward;
- (void)_positionOverlayPanelOverSourceDatePicker;
- (void)_positionOverlayWithSourceSubfieldsFrame:(NSRect)frame isRTL:(BOOL)rtl;
- (void)_selectNextKeyViewHidingPanel:(id)panel;
- (void)_selectPreviousKeyViewHidingPanel:(id)panel;
- (int)_selectedSubfieldElement;
- (void)_setDatePickerElements:(NSUInteger)elements;
- (void)_setDateValue:(NSDate *)value;
- (void)_setSelectedSubfieldElement:(int)element;
- (void)_setUpPanelWithSourceWindow:(id)window;
- (void)_showOverlayWithSourceSubfieldsFrame:(NSRect)frame elementFlags:(NSUInteger)flags
 locale:(id)locale calendar:(id)calendar timeZone:(id)zone font:(id)font sourceWindow:(id)window;
- (void)_showOverlayWithSourceSubfieldsFrame:(NSRect)frame elementFlags:(NSUInteger)flags
 locale:(id)locale calendar:(id)calendar timeZone:(id)zone font:(id)font sourceWindow:(id)window
 minDate:(NSDate *)minimum maxDate:(NSDate *)maximum;
- (NSSize)_sizeOverlayPickersToFit;
- (id)_windowMaskPresentingUpward:(BOOL)upward;
- (void)applyWindowMaskImagePresentingUpward:(BOOL)upward;
- (void)show;
@end
