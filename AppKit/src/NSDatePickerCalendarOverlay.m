// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePickerCalendarOverlay.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSDatePicker.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>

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
- (void)close { [(id)_overlayPanel orderOut:nil]; _overlayPanel = nil; }
- (void)_arrangePickersForRTL:(BOOL)rtl presentingUpward:(BOOL)upward
{
    // TODO: Match picker placement and ordering to Tahoe's overlay geometry.
    (void)rtl; (void)upward;
}
- (void)_configureWithSourceDatePicker:(NSDatePicker *)picker sourceWindow:(id)window
{
    _sourceDatePicker = picker;
    _dateValue = picker.dateValue;
    (void)window;
}
- (NSUInteger)_datePickerElements { return _sourceDatePicker.datePickerElements; }
- (void)_datePickerPanelShouldClose:(id)panel { (void)panel; [self close]; }
- (BOOL)_eventLocationIsContainedInMask:(id)event
{
    // TODO: Convert the event point into mask-local coordinates.
    return _maskPath != nil && [event respondsToSelector:@selector(locationInWindow)] &&
           [_maskPath containsPoint:[event locationInWindow]];
}
- (NSBezierPath *)_maskPathForRTL:(BOOL)rtl presentingUpward:(BOOL)upward
{
    (void)rtl; (void)upward; return _maskPath;
}
- (void)_positionOverlayPanelOverSourceDatePicker
{
    // TODO: Convert source-picker screen coordinates and clamp to the active screen.
}
- (void)_positionOverlayWithSourceSubfieldsFrame:(NSRect)frame isRTL:(BOOL)rtl
{
    (void)rtl;
    [(id)_overlayPanel setFrame:frame display:YES];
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
    // TODO: Track the focused field element without changing measured ivars.
    return 0;
}
- (void)_setDatePickerElements:(NSUInteger)elements
{
    _textDatePicker.datePickerElements = elements;
    _calendarDatePicker.datePickerElements = elements;
}
- (void)_setSelectedSubfieldElement:(int)element
{
    // TODO: Apply selection to the text picker without changing measured ivars.
    (void)element;
}
- (void)_setUpPanelWithSourceWindow:(id)window
{
    // TODO: Construct and configure the overlay panel.
    (void)window;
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
    // TODO: Size/configure both pickers from locale, calendar and font metrics.
    (void)frame; (void)flags; (void)locale; (void)calendar; (void)zone; (void)font;
    (void)window; (void)minimum; (void)maximum; [self show];
}
- (NSSize)_sizeOverlayPickersToFit
{
    // TODO: Measure picker content after configuring its date elements.
    return NSZeroSize;
}
- (id)_windowMaskPresentingUpward:(BOOL)upward
{
    // TODO: Build orientation-specific rounded masks for the overlay window.
    (void)upward;
    return _maskPath;
}
- (void)applyWindowMaskImagePresentingUpward:(BOOL)upward
{
    // TODO: Rasterize and install the rounded overlay mask image.
    (void)upward;
}
- (void)show { [(id)_overlayPanel makeKeyAndOrderFront:nil]; }
@end
