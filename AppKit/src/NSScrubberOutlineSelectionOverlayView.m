// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubberOutlineSelectionOverlayView.h>
#import <AppKit/NSEdgeInsets.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsOutlineShowHighlightKey;
@implementation NSScrubberOutlineSelectionOverlayView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) _allowsHighlight = 1;
    return self;
}
- (BOOL)showsHighlight { return [objc_getAssociatedObject(self, &PearsOutlineShowHighlightKey) boolValue]; }
- (void)setShowsHighlight:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsOutlineShowHighlightKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(1.0, 1.0, 1.0, 1.0); }
- (CGFloat)itemCornerRadius { return 5.0; }
- (BOOL)wantsUpdateLayer { return YES; }
- (BOOL)_shouldDraw { return self.isSelected || (self.showsHighlight && self.isHighlighted); }
- (void)_previousDrawStateSelected:(char *)selected highlighted:(char *)highlighted
{
    if (selected) *selected = _previousDrawSelected;
    if (highlighted) *highlighted = _previousDrawHighlight;
}
- (void)_setPreviousDrawStateSelected:(BOOL)selected highlighted:(BOOL)highlighted
{
    _previousDrawSelected = selected != NO; _previousDrawHighlight = highlighted != NO;
}
- (void)_outlineCommonInit { _allowsHighlight = 1; }
- (id)_coreUIDrawOptions { /* TODO: Supply the private CoreUI option dictionary. */ return nil; }
- (void)updateLayer
{
    BOOL draw = [self _shouldDraw];
    // TODO: Draw the selected/highlight outline using the Tahoe CoreUI rendition.
    id layer = (id)self.layer;
    NSColor *chosen = draw ? [NSColor clearColor] : nil;
    id color = chosen != nil
        ? ((id (*)(id, SEL))objc_msgSend)(chosen, sel_registerName("CGColor")) : nil;
    ((void (*)(id, SEL, id))objc_msgSend)(layer, @selector(setBackgroundColor:), color);
    [self _setPreviousDrawStateSelected:self.isSelected highlighted:self.isHighlighted];
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeBool:self.showsHighlight forKey:@"showsHighlight"]; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithFrame:NSZeroRect];
    if (self) self.showsHighlight = [coder decodeBoolForKey:@"showsHighlight"];
    return self;
}
@end
