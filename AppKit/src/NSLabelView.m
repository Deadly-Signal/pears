// SPDX-License-Identifier: MIT
#import <AppKit/NSLabelView.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <CoreGraphics/CGContext.h>

static char PearsLabelImagePositionKey;
static char PearsLabelMultipleSelectionKey;

@implementation NSLabelView
- (unsigned long long)imagePosition
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsLabelImagePositionKey);
    return value == nil ? 0 : value.unsignedLongLongValue;
}
- (void)setImagePosition:(unsigned long long)position
{
    objc_setAssociatedObject(self, &PearsLabelImagePositionKey, @(position),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (signed char)allowsMultipleSelection
{
    return [objc_getAssociatedObject(self, &PearsLabelMultipleSelectionKey) boolValue];
}
- (void)setAllowsMultipleSelection:(signed char)value
{
    objc_setAssociatedObject(self, &PearsLabelMultipleSelectionKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    [self.cell drawInteriorWithFrame:self.bounds inView:self];
}
- (void)mouseDown:(id)event
{
    NSPoint point = [event locationInWindow];
    point = [self convertPoint:point fromView:nil];
    CGFloat width = self.bounds.size.width;
    if (width <= 0.0)
        return;
    NSInteger part = (NSInteger)((point.x - NSMinX(self.bounds)) * 7.0 / width);
    if (part < 0 || part >= 7)
        return;
    NSLabelViewCell *cell = (NSLabelViewCell *)self.cell;
    cell.focusedPart = part;
    [cell performClick:event];
}
@end

@implementation NSLabelViewCell
- (id)init
{
    self = [super init];
    if (self != nil) {
        _selectedParts = 0;
        _hoveredPart = -1;
        _focusedPart = -1;
    }
    return self;
}
- (long long)numParts { return 7; }
- (long long)diskLabelValues { return _selectedParts; }
- (void)setDiskLabelValues:(long long)values
{
    _selectedParts = values & ((1LL << self.numParts) - 1);
    [self.controlView setNeedsDisplay:YES];
}
- (unsigned long long)imagePosition { return _imagePosition; }
- (void)setImagePosition:(unsigned long long)position
{
    _imagePosition = position;
    [self.controlView setNeedsDisplay:YES];
}
- (signed char)allowsMultipleSelection { return _allowsMultipleSelection; }
- (void)setAllowsMultipleSelection:(signed char)value { _allowsMultipleSelection = value != 0; }
- (long long)focusedPart { return _focusedPart; }
- (void)setFocusedPart:(long long)part
{
    _focusedPart = part >= 0 && part < self.numParts ? part : -1;
    [self.controlView setNeedsDisplay:YES];
}
- (long long)hoveredPart { return _hoveredPart; }
- (void)setHoveredPart:(long long)part
{
    _hoveredPart = part >= 0 && part < self.numParts ? part : -1;
    [self.controlView setNeedsDisplay:YES];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL || frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return;
    CGFloat side = MIN(frame.size.width / self.numParts, frame.size.height);
    CGFloat y = NSMidY(frame) - side / 2.0;
    for (long long part = 0; part < self.numParts; part++) {
        NSRect partRect = NSMakeRect(NSMinX(frame) + side * part, y, side, side);
        NSColor *color = (_selectedParts & (1LL << part)) != 0 ?
            [NSColor colorWithCalibratedRed:0.25 green:0.48 blue:0.82 alpha:1.0] :
            [NSColor colorWithCalibratedWhite:0.82 alpha:1.0];
        [color setFill];
        CGContextFillEllipseInRect(context, partRect);
        if (part == _hoveredPart || part == _focusedPart) {
            [[NSColor controlTextColor] setStroke];
            CGContextStrokeEllipseInRect(context, NSInsetRect(partRect, 1.0, 1.0));
        }
    }
}
- (void)performClick:(id)sender
{
    (void)sender;
    long long part = _focusedPart < 0 ? 0 : _focusedPart;
    if (_allowsMultipleSelection)
        _selectedParts ^= 1LL << part;
    else
        _selectedParts = 1LL << part;
    [self.controlView setNeedsDisplay:YES];
    [self sendAction];
}
- (id)accessibilityRoleAttribute { return @"AXRadioGroup"; }
- (id)accessibilityValueAttribute { return @(self.diskLabelValues); }
- (id)accessibilityAttributeNames
{
    return @[@"AXRole", @"AXValue", @"AXChildren", @"AXFocusedUIElement"];
}
- (id)accessibilityChildrenAttribute
{
    NSMutableArray *children = [NSMutableArray arrayWithCapacity:(NSUInteger)self.numParts];
    for (long long part = 0; part < self.numParts; part++)
        [children addObject:@(part)];
    return children;
}
- (id)accessibilityDescriptionOfChild:(id)child
{
    return [NSString stringWithFormat:@"Label %lld", [child longLongValue] + 1];
}
- (id)accessibilityFocusedUIElement { return @(_focusedPart); }
@end
