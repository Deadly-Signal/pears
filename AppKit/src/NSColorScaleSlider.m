// SPDX-License-Identifier: MIT
#import <AppKit/NSColorScaleSlider.h>

@implementation NSColorScaleSlider
+ (void)setCellClass:(Class)cellClass
{
    (void)cellClass;
}
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        [self setCell:[[NSColorScaleSliderCell alloc] init]];
    return self;
}
- (void)setColor:(NSColor *)color
{
    if ([self.cell respondsToSelector:@selector(setColor:)])
        [(NSColorScaleSliderCell *)self.cell setColor:color];
    [self setNeedsDisplay:YES];
}
- (void)setDrawsTrackAsColorScaleType:(NSInteger)type
{
    [(NSColorScaleSliderCell *)self.cell setDrawsTrackAsColorScaleType:type];
}
- (BOOL)flippedHorizontally
{
    return [(NSColorScaleSliderCell *)self.cell flippedHorizontally];
}
- (void)setFlippedHorizontally:(BOOL)value
{
    [(NSColorScaleSliderCell *)self.cell setFlippedHorizontally:value];
}
- (NSEdgeInsets)alignmentRectInsets { return (NSEdgeInsets){0, 0, 0, 0}; }
@end
