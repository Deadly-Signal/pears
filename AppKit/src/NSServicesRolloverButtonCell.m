// SPDX-License-Identifier: MIT

#import <AppKit/NSServicesRolloverButtonCell.h>
#import <AppKit/NSColor.h>

@implementation NSServicesRolloverButtonCell
+ (instancetype)serviceRolloverButtonCellForStyle:(long long)style {
    return [[self alloc] initWithStyle:style];
}
- (instancetype)initWithStyle:(long long)style {
    self = [super initTextCell:@""];
    if (self != nil) _style = style;
    return self;
}
- (long long)style { return _style; }
- (NSRect)rectForBounds:(NSRect)bounds preferredEdge:(NSUInteger)edge {
    (void)edge;
    return NSInsetRect(bounds, 2.0, 2.0);
}
- (signed char)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view
             untilMouseUp:(signed char)untilMouseUp {
    return (signed char)[super trackMouse:event inRect:rect ofView:view
                             untilMouseUp:untilMouseUp];
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view {
    (void)view;
    if (self.isHighlighted) {
        [[NSColor selectedControlColor] set];
        NSRectFill(NSInsetRect(frame, 1.0, 1.0));
    }
    [super drawWithFrame:frame inView:view];
}
@end
