// SPDX-License-Identifier: MIT
#import <AppKit/NSDatePickerCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSTextFieldCell.h>
#import <CoreGraphics/CGContext.h>
#import <Foundation/NSDateFormatter.h>
#import <Foundation/NSString.h>
#import <math.h>

static NSDate *NSDatePickerCellConstrainedDate(NSDatePickerCell *cell,
                                                NSDate *date)
{
    NSDate *value = date ?: [NSDate date];
    NSDate *minimum = cell.minDate;
    NSDate *maximum = cell.maxDate;
    if (minimum != nil && [value compare:minimum] == NSOrderedAscending)
        value = minimum;
    if (maximum != nil && [value compare:maximum] == NSOrderedDescending)
        value = maximum;
    return value;
}

static NSUInteger NSDatePickerCellElementOrder(NSDatePickerCell *cell,
                                                int element)
{
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    if (cell.locale != nil)
        formatter.locale = cell.locale;
    if (cell.calendar != nil)
        formatter.calendar = cell.calendar;
    if (cell.timeZone != nil)
        formatter.timeZone = cell.timeZone;
    BOOL dateElement = element == 0x0100 || element == 0x0080 ||
                       element == 0x0040 || element == 0x0020;
    formatter.dateStyle = dateElement ? NSDateFormatterMediumStyle
                                      : NSDateFormatterNoStyle;
    formatter.timeStyle = dateElement ? NSDateFormatterNoStyle
                                      : NSDateFormatterShortStyle;
    NSString *format = formatter.dateFormat ?: @"";
    unichar target = element == 0x0100 ? 'G' :
        element == 0x0080 ? 'y' : element == 0x0040 ? 'M' :
        element == 0x0020 ? 'd' : element == 0x0004 ? 'H' :
        element == 0x0008 ? 'm' : element == 0x0002 ? 's' : 'z';
    NSUInteger position = [format length];
    for (NSUInteger index = 0; index < [format length]; index++) {
        unichar character = [format characterAtIndex:index];
        if (character == target ||
            (target == 'H' && (character == 'h' || character == 'k' ||
                               character == 'K'))) {
            position = index;
            break;
        }
    }
    return position;
}

@implementation NSDatePickerCell

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _timeInterval = 0.0;
        _dcFlags.controlStyle = NSTextFieldDatePickerStyle;
        _dcFlags.controlMode = NSSingleDateMode;
        _dcFlags.elements = NSYearMonthDayDatePickerElementFlag;
        self.objectValue = [NSDate date];
    }
    return self;
}

- (instancetype)initTextCell:(NSString *)string
{
    self = [self init];
    if (self != nil && [string length] != 0)
        [self setStringValue:string];
    return self;
}

- (NSDate *)dateValue
{
    return [self objectValue] ?: [NSDate date];
}

- (void)setDateValue:(NSDate *)value
{
    NSDate *constrained = NSDatePickerCellConstrainedDate(self, value);
    [super setObjectValue:constrained];
    _timeInterval = 0.0;
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (void)setObjectValue:(id)value
{
    if ([value isKindOfClass:[NSDate class]]) {
        [self setDateValue:value];
        return;
    }
    [super setObjectValue:value];
}

- (NSTimeInterval)timeInterval
{
    return _timeInterval;
}

- (void)setTimeInterval:(NSTimeInterval)interval
{
    if (!isfinite(interval))
        return;
    _timeInterval = fmax(0.0, interval);
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (NSDate *)minDate { return _minDate; }
- (NSDate *)maxDate { return _maxDate; }

- (void)setMinDate:(NSDate *)date
{
    _minDate = [date copy];
    [self setDateValue:self.dateValue];
}

- (void)setMaxDate:(NSDate *)date
{
    _maxDate = [date copy];
    [self setDateValue:self.dateValue];
}

- (NSDatePickerStyle)datePickerStyle { return (NSDatePickerStyle)_dcFlags.controlStyle; }
- (void)setDatePickerStyle:(NSDatePickerStyle)style
{
    _dcFlags.controlStyle = (style <= NSTextFieldDatePickerStyle)
        ? (unsigned int)style : NSTextFieldDatePickerStyle;
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (NSDatePickerMode)datePickerMode { return (NSDatePickerMode)_dcFlags.controlMode; }
- (void)setDatePickerMode:(NSDatePickerMode)mode
{
    _dcFlags.controlMode = (mode == NSRangeDateMode)
        ? NSRangeDateMode : NSSingleDateMode;
    // TODO: Model Tahoe's private range object and its independent endpoints.
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (NSDatePickerElementFlags)datePickerElements
{
    return (NSDatePickerElementFlags)_dcFlags.elements;
}

- (int)_selectedSubfieldElement
{
    static const int fallbackElements[] = {
        0x0100, 0x0080, 0x0040, 0x0020, 0x0004, 0x0008, 0x0002, 0x0010
    };
    int orderedElements[sizeof(fallbackElements) / sizeof(fallbackElements[0])];
    NSUInteger orderedCount = 0;
    for (NSUInteger index = 0;
         index < sizeof(fallbackElements) / sizeof(fallbackElements[0]); index++) {
        int element = fallbackElements[index];
        if ((self.datePickerElements & (NSUInteger)element) == 0)
            continue;
        NSUInteger insertion = orderedCount;
        NSUInteger order = NSDatePickerCellElementOrder(self, element);
        while (insertion > 0 &&
               NSDatePickerCellElementOrder(self, orderedElements[insertion - 1]) > order) {
            orderedElements[insertion] = orderedElements[insertion - 1];
            insertion--;
        }
        orderedElements[insertion] = element;
        orderedCount++;
    }
    int visible[sizeof(orderedElements) / sizeof(orderedElements[0])];
    NSUInteger count = 0;
    for (NSUInteger index = 0; index < orderedCount; index++)
        visible[count++] = orderedElements[index];
    if (count == 0)
        return 0;
    NSUInteger selected = _indexOfSelectedSubfield < 0
        ? 0U : (NSUInteger)_indexOfSelectedSubfield;
    if (selected >= count)
        selected = count - 1;
    return visible[selected];
}

- (BOOL)_selectSubfieldWithElement:(int)element
{
    static const int fallbackElements[] = {
        0x0100, 0x0080, 0x0040, 0x0020, 0x0004, 0x0008, 0x0002, 0x0010
    };
    int orderedElements[sizeof(fallbackElements) / sizeof(fallbackElements[0])];
    NSUInteger orderedCount = 0;
    for (NSUInteger index = 0;
         index < sizeof(fallbackElements) / sizeof(fallbackElements[0]); index++) {
        int candidate = fallbackElements[index];
        if ((self.datePickerElements & (NSUInteger)candidate) == 0)
            continue;
        NSUInteger insertion = orderedCount;
        NSUInteger order = NSDatePickerCellElementOrder(self, candidate);
        while (insertion > 0 &&
               NSDatePickerCellElementOrder(self, orderedElements[insertion - 1]) > order) {
            orderedElements[insertion] = orderedElements[insertion - 1];
            insertion--;
        }
        orderedElements[insertion] = candidate;
        orderedCount++;
    }
    NSUInteger visibleIndex = 0;
    for (NSUInteger index = 0; index < orderedCount; index++) {
        int candidate = orderedElements[index];
        if (candidate == element) {
            _indexOfSelectedSubfield = (int)visibleIndex;
            return YES;
        }
        visibleIndex++;
    }
    return NO;
}

- (void)setDatePickerElements:(NSDatePickerElementFlags)elements
{
    _dcFlags.elements = (unsigned int)(elements & 0xffffU);
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (NSCalendar *)calendar { return _calendar; }
- (void)setCalendar:(NSCalendar *)calendar
{
    _calendar = [calendar copy];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (NSLocale *)locale { return _locale; }
- (void)setLocale:(NSLocale *)locale
{
    _locale = [locale copy];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (NSTimeZone *)timeZone { return _timeZone; }
- (void)setTimeZone:(NSTimeZone *)zone
{
    _timeZone = [zone copy];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)color
{
    _backgroundColor = [color copy];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (NSColor *)textColor { return _textColor; }
- (void)setTextColor:(NSColor *)color
{
    _textColor = [color copy];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (BOOL)drawsBackground { return _dcFlags.drawsBackground != 0; }
- (void)setDrawsBackground:(BOOL)draw
{
    _dcFlags.drawsBackground = draw ? 1U : 0U;
    [(NSView *)self.controlView setNeedsDisplay:YES];
}
- (id<NSDatePickerCellDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSDatePickerCellDelegate>)delegate { _delegate = delegate; }

- (NSString *)stringValue
{
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    if (_locale != nil)
        formatter.locale = _locale;
    if (_calendar != nil)
        formatter.calendar = _calendar;
    if (_timeZone != nil)
        formatter.timeZone = _timeZone;
    BOOL hasDate = (self.datePickerElements &
                    (NSYearMonthDatePickerElementFlag |
                     NSYearMonthDayDatePickerElementFlag |
                     NSEraDatePickerElementFlag)) != 0;
    BOOL hasTime = (self.datePickerElements &
                    (NSHourMinuteDatePickerElementFlag |
                     NSHourMinuteSecondDatePickerElementFlag)) != 0;
    formatter.dateStyle = hasDate ? NSDateFormatterMediumStyle
                                  : NSDateFormatterNoStyle;
    formatter.timeStyle = hasTime ? NSDateFormatterShortStyle
                                  : NSDateFormatterNoStyle;
    return [formatter stringFromDate:self.dateValue] ?: @"";
}

- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL || frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(frame.origin.x, frame.origin.y,
                                             frame.size.width, frame.size.height));
    if (self.drawsBackground && _backgroundColor != nil) {
        [_backgroundColor setFill];
        CGContextFillRect(context, CGRectMake(frame.origin.x, frame.origin.y,
                                               frame.size.width, frame.size.height));
    }
    NSColor *savedTextColor = _textField.textColor;
    if (_textField != nil && _textColor != nil)
        _textField.textColor = _textColor;
    [super drawWithFrame:frame inView:view];
    if (_textField != nil)
        _textField.textColor = savedTextColor;
    // TODO: Apply textColor if the private backing text-field cell is unavailable.
    CGContextRestoreGState(context);
}

- (BOOL)keyDown:(id)event inRect:(NSRect)rect ofView:(id)view
{
    (void)rect;
    (void)view;
    NSString *characters = [(NSEvent *)event charactersIgnoringModifiers];
    unichar character = [characters length] ? [characters characterAtIndex:0] : 0;
    NSTimeInterval delta = character == 0xf702 || character == 0xf701
        ? -86400.0 : character == 0xf703 || character == 0xf700
        ? 86400.0 : 0.0;
    if (delta == 0.0)
        return NO;
    NSDate *proposedDate = [self.dateValue dateByAddingTimeInterval:delta];
    NSDate *validatedDate = proposedDate;
    NSTimeInterval proposedInterval = self.timeInterval;
    id<NSDatePickerCellDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:
             @selector(datePickerCell:validateProposedDateValue:timeInterval:)])
        [delegate datePickerCell:self
          validateProposedDateValue:&validatedDate
                      timeInterval:&proposedInterval];
    self.dateValue = validatedDate;
    self.timeInterval = proposedInterval;
    if ([delegate respondsToSelector:@selector(datePickerCell:didChangeToDate:)])
        [delegate datePickerCell:self didChangeToDate:self.dateValue];
    return YES;
}

- (BOOL)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view
      untilMouseUp:(BOOL)untilMouseUp
{
    if (event == nil || view == nil)
        return NO;
    NSPoint point = [(NSEvent *)event locationInWindow];
    if ([view respondsToSelector:@selector(convertPoint:fromView:)])
        point = [view convertPoint:point fromView:nil];
    if (!NSPointInRect(point, rect))
        return NO;

    static const int elements[] = {
        0x0100, 0x0080, 0x0040, 0x0020, 0x0004, 0x0008, 0x0002, 0x0010
    };
    int ordered[sizeof(elements) / sizeof(elements[0])];
    NSUInteger visibleCount = 0;
    for (NSUInteger index = 0; index < sizeof(elements) / sizeof(elements[0]); index++) {
        int element = elements[index];
        if ((self.datePickerElements & (NSUInteger)element) == 0)
            continue;
        NSUInteger position = NSDatePickerCellElementOrder(self, element);
        NSUInteger insertion = visibleCount;
        while (insertion > 0 &&
               NSDatePickerCellElementOrder(self, ordered[insertion - 1]) > position) {
            ordered[insertion] = ordered[insertion - 1];
            insertion--;
        }
        ordered[insertion] = element;
        visibleCount++;
    }
    if (visibleCount != 0) {
        CGFloat fraction = rect.size.width > 0.0
            ? (point.x - rect.origin.x) / rect.size.width : 0.0;
        NSUInteger selected = (NSUInteger)floor(fmax(0.0, fmin(0.999999, fraction)) *
                                                 (CGFloat)visibleCount);
        (void)[self _selectSubfieldWithElement:ordered[selected]];
    }
    return [super trackMouse:event inRect:rect ofView:view untilMouseUp:untilMouseUp];
}

- (id)accessibilityValue { return self.dateValue; }
- (id)accessibilityRole { return @"AXDateField"; }

- (id)copyWithZone:(NSZone *)zone
{
    NSDatePickerCell *copy = [[[self class] alloc] init];
    copy.datePickerStyle = self.datePickerStyle;
    copy.datePickerMode = self.datePickerMode;
    copy.datePickerElements = self.datePickerElements;
    copy.dateValue = self.dateValue;
    copy.timeInterval = self.timeInterval;
    copy.minDate = self.minDate;
    copy.maxDate = self.maxDate;
    copy.calendar = self.calendar;
    copy.locale = self.locale;
    copy.timeZone = self.timeZone;
    copy.backgroundColor = self.backgroundColor;
    copy.textColor = self.textColor;
    copy.drawsBackground = self.drawsBackground;
    copy.delegate = self.delegate;
    return copy;
}

@end
