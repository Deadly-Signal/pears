// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSwatchScrubberItemView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <objc/runtime.h>

@interface NSObject (PearsScrubberLayoutAttributeAccess)
- (NSRect)frame;
- (double)alpha;
- (BOOL)isSelected;
- (BOOL)isHighlighted;
@end

static char NSColorSwatchColorKey;

@implementation NSScrubberArrangedView
- (BOOL)isSelected { return _selected != 0; }
- (void)setSelected:(BOOL)value { _selected = value != NO; }
- (BOOL)isHighlighted { return _highlighted != 0; }
- (void)setHighlighted:(BOOL)value { _highlighted = value != NO; }
- (void)applyLayoutAttributes:(id)attributes
{
    if ([attributes respondsToSelector:@selector(frame)])
        [self setFrame:[attributes frame]];
    if ([attributes respondsToSelector:@selector(alpha)])
        [self setAlphaValue:[attributes alpha]];
    if ([attributes respondsToSelector:@selector(isSelected)])
        self.selected = [attributes isSelected];
    if ([attributes respondsToSelector:@selector(isHighlighted)])
        self.highlighted = [attributes isHighlighted];
}
@end

@implementation NSScrubberItemView
- (void)prepareForReuse
{
    self.selected = NO;
    self.highlighted = NO;
    _background = nil;
    _foreground = nil;
    _maskOne = nil;
    _maskTwo = nil;
    _edge = 0;
}
- (void)applyLayoutAttributes:(id)attributes
{
    [super applyLayoutAttributes:attributes];
}
@end

@implementation NSColorSwatchScrubberItemView
- (NSColor *)color { return objc_getAssociatedObject(self, &NSColorSwatchColorKey); }
- (void)setColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &NSColorSwatchColorKey, color,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (BOOL)isLeftmostItem { return _isLeftmostItem != 0; }
- (void)setIsLeftmostItem:(BOOL)value
{
    _isLeftmostItem = value != NO;
    [self setNeedsDisplay:YES];
}
- (BOOL)isRightmostItem { return _isRightmostItem != 0; }
- (void)setIsRightmostItem:(BOOL)value
{
    _isRightmostItem = value != NO;
    [self setNeedsDisplay:YES];
}
- (BOOL)forceOutline { return _forceOutline != 0; }
- (void)setForceOutline:(BOOL)value
{
    _forceOutline = value != NO;
    [self setNeedsDisplay:YES];
}
- (void)prepareForReuse
{
    [super prepareForReuse];
    self.color = nil;
    self.isLeftmostItem = NO;
    self.isRightmostItem = NO;
    self.forceOutline = NO;
}
- (void)applyLayoutAttributes:(id)attributes
{
    [super applyLayoutAttributes:attributes];
    [self setNeedsDisplay:YES];
}
- (void)layout { [super layout]; }
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    NSRect bounds = self.bounds;
    NSColor *color = self.color ?: [NSColor clearColor];
    [color setFill];
    NSRectFill(NSInsetRect(bounds, 2.0, 2.0));
    if (self.forceOutline || self.isLeftmostItem || self.isRightmostItem) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(NSInsetRect(bounds, 1.0, 1.0));
    }
}
@end
