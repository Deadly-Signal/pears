// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicatorCell.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <objc/message.h>
#import <math.h>
#import <limits.h>

@implementation NSLevelIndicatorCell

+ (BOOL)prefersTrackingUntilMouseUp { return NO; }

- (instancetype)init
{
    return [self initWithLevelIndicatorStyle:NSRelevancyLevelIndicatorStyle];
}

- (instancetype)initWithLevelIndicatorStyle:(NSLevelIndicatorStyle)style
{
    self = [super initTextCell:@""];
    if (self) {
        _minValue = 0.0;
        _maxValue = 5.0;
        _warningValue = 3.0;
        _criticalValue = 4.0;
        _numberOfTickMarks = 0;
        _numberOfMajorTickMarks = 0;
        _liFlags.indicatorStyle = (unsigned int)(style & 0xf);
        _liFlags.selectable = 1;
    }
    return self;
}

- (double)minValue { return _minValue; }
- (double)maxValue { return _maxValue; }
- (double)warningValue { return _warningValue; }
- (double)criticalValue { return _criticalValue; }
- (double)doubleValue { return _value; }
- (void)setDoubleValue:(double)value
{
    if (!isfinite(value))
        return;
    _value = fmin(_maxValue, fmax(_minValue, value));
}
- (void)setMinValue:(double)value
{
    if (!isfinite(value))
        return;
    _minValue = value;
    if (_maxValue < value)
        _maxValue = value;
    [self setDoubleValue:_value];
}
- (void)setMaxValue:(double)value
{
    if (!isfinite(value))
        return;
    _maxValue = fmax(_minValue, value);
    [self setDoubleValue:_value];
}
- (void)setWarningValue:(double)value
{
    if (isfinite(value))
        _warningValue = value;
}
- (void)setCriticalValue:(double)value
{
    if (isfinite(value))
        _criticalValue = value;
}
- (NSLevelIndicatorStyle)levelIndicatorStyle { return _liFlags.indicatorStyle; }
- (void)setLevelIndicatorStyle:(NSLevelIndicatorStyle)style
{ _liFlags.indicatorStyle = (unsigned int)(style & 0xf); }
- (NSTickMarkPosition)tickMarkPosition { return _liFlags.tickMarkPosition; }
- (void)setTickMarkPosition:(NSTickMarkPosition)position
{ _liFlags.tickMarkPosition = (unsigned int)(position & 1); }
- (long long)numberOfTickMarks { return _numberOfTickMarks; }
- (void)setNumberOfTickMarks:(long long)count
{ _numberOfTickMarks = (int)(count < 0 ? 0 : count > INT_MAX ? INT_MAX : count); }
- (long long)numberOfMajorTickMarks { return _numberOfMajorTickMarks; }
- (void)setNumberOfMajorTickMarks:(long long)count
{ _numberOfMajorTickMarks = (int)(count < 0 ? 0 : count > INT_MAX ? INT_MAX : count); }
- (BOOL)isEditable { return _liFlags.selectable; }
- (void)setEditable:(signed char)editable
{ _liFlags.selectable = editable != 0; }
- (NSSize)indicatorSize
{
    SEL selector = sel_registerName("indicatorSize");
    id provider = _visualProvider;
    if (provider != nil && [provider respondsToSelector:selector]) {
        NSSize (*sendSize)(id, SEL) = (NSSize (*)(id, SEL))objc_msgSend;
        NSSize size = sendSize(provider, selector);
        if (isfinite(size.width) && isfinite(size.height) &&
            size.width > 0.0 && size.height > 0.0)
            return size;
    }
    // Conservative intrinsic-size fallback when no style visual provider is installed.
    return NSMakeSize(100.0, 12.0);
}
- (NSRect)rectOfTickMarkAtIndex:(long long)index
{
    if (index < 0 || index >= _numberOfTickMarks || _numberOfTickMarks < 2)
        return NSZeroRect;
    NSRect bounds = [self drawingRectForBounds:NSMakeRect(0, 0, 100, 12)];
    double step = NSWidth(bounds) / (double)(_numberOfTickMarks - 1);
    return NSMakeRect(NSMinX(bounds) + step * (double)index, NSMinY(bounds),
                      1.0, NSHeight(bounds));
}
- (double)tickMarkValueAtIndex:(long long)index
{
    if (index < 0 || index >= _numberOfTickMarks || _numberOfTickMarks < 2)
        return _minValue;
    return _minValue + (_maxValue - _minValue) * (double)index /
           (double)(_numberOfTickMarks - 1);
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{ [self drawInteriorWithFrame:frame inView:view]; }
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    if (NSWidth(frame) <= 0.0 || NSHeight(frame) <= 0.0)
        return;
    if (NSGraphicsContext.currentContext.CGContext == NULL)
        return;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(frame.origin.x, frame.origin.y,
                                             frame.size.width, frame.size.height));
    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(frame);
    double span = _maxValue - _minValue;
    double fraction = span > 0.0 ? (_value - _minValue) / span : 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));
    NSColor *fillColor = _value >= _criticalValue ? [NSColor redColor]
        : _value >= _warningValue
        ? [NSColor colorWithCalibratedRed:0.95 green:0.62 blue:0.12 alpha:1.0]
        : [NSColor selectedControlColor];
    if (self.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle &&
        _numberOfTickMarks > 0) {
        long long count = (long long)fmin((double)_numberOfTickMarks,
                                          fmax(1.0, floor(frame.size.width)));
        long long visible = (long long)floor(fraction * (double)count + 0.5);
        CGFloat gap = count > 1 ? 1.0 : 0.0;
        CGFloat slotWidth = fmax(0.0, (frame.size.width -
            gap * (CGFloat)(count - 1)) / (CGFloat)count);
        for (long long index = 0; index < count; index++) {
            NSRect slot = NSMakeRect(frame.origin.x +
                (CGFloat)index * (slotWidth + gap), frame.origin.y,
                slotWidth, frame.size.height);
            [(index < visible) ? fillColor : [NSColor controlBackgroundColor] setFill];
            NSRectFill(slot);
        }
    } else {
        NSRect fill = frame;
        fill.size.width *= fraction;
        [fillColor setFill];
        NSRectFill(fill);
    }
    CGContextRestoreGState(context);
    (void)view;
}
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view
{ (void)point; (void)view; return self.isEditable; }
- (BOOL)continueTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view
{
    (void)lastPoint;
    NSRect bounds = self.controlView == nil ? NSZeroRect : [(id)self.controlView bounds];
    if (!self.isEditable || NSWidth(bounds) <= 0.0) return NO;
    double fraction = fmin(1.0, fmax(0.0,
        (point.x - NSMinX(bounds)) / NSWidth(bounds)));
    [self setDoubleValue:_minValue + (_maxValue - _minValue) * fraction];
    return YES;
}
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view mouseIsUp:(BOOL)up
{ (void)lastPoint; (void)point; (void)view; (void)up; }
- (BOOL)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view untilMouseUp:(BOOL)up
{
    return self.isEditable ? [super trackMouse:event inRect:rect ofView:view
                                   untilMouseUp:up] : NO;
}
- (id)accessibilityRoleAttribute { return @"NSAccessibilityLevelIndicatorRole"; }
- (id)accessibilityValueAttribute { return @(_value); }
- (id)accessibilityMinValueAttribute { return @(_minValue); }
- (id)accessibilityMaxValueAttribute { return @(_maxValue); }
- (id)accessibilityWarningValueAttribute { return @(_warningValue); }
- (id)accessibilityCriticalValueAttribute { return @(_criticalValue); }
- (id)copyWithZone:(NSZone *)zone
{
    NSLevelIndicatorCell *copy = [[[self class] alloc] initWithLevelIndicatorStyle:self.levelIndicatorStyle];
    copy->_value = _value;
    copy->_minValue = _minValue;
    copy->_maxValue = _maxValue;
    copy->_warningValue = _warningValue;
    copy->_criticalValue = _criticalValue;
    copy->_numberOfTickMarks = _numberOfTickMarks;
    copy->_numberOfMajorTickMarks = _numberOfMajorTickMarks;
    copy->_liFlags = _liFlags;
    return copy;
}
@end
