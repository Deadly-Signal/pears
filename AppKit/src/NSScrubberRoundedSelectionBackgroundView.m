// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubberRoundedSelectionBackgroundView.h>
#import <AppKit/NSEdgeInsets.h>
#import <Foundation/NSSet.h>
#import <objc/message.h>
#import <AppKit/NSColor.h>

@implementation NSScrubberRoundedSelectionBackgroundView
- (instancetype)initWithFrame:(NSRect)frame { self = [super initWithFrame:frame]; return self; }
- (NSColor *)tintColor { return _tintColor; }
- (void)setTintColor:(NSColor *)color
{
    if (_tintColor == color) return;
    _tintColor = [color copy];
    [self setNeedsDisplay:YES];
}
+ (NSSet *)keyPathsForValuesInvalidatingDisplay { return [NSSet setWithObject:@"tintColor"]; }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(1.0, 1.0, 1.0, 1.0); }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer
{
    // TODO: Match Tahoe's exact selection tint, insets, and corner treatment.
    id layer = (id)self.layer;
    NSColor *chosen = self.isSelected ? (_tintColor ?: [NSColor selectedControlColor]) : [NSColor clearColor];
    id color = ((id (*)(id, SEL))objc_msgSend)(chosen, sel_registerName("CGColor"));
    ((void (*)(id, SEL, id))objc_msgSend)(layer, @selector(setBackgroundColor:), color);
    ((void (*)(id, SEL, double))objc_msgSend)(layer, @selector(setCornerRadius:), 5.0);
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_tintColor forKey:@"tintColor"]; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithFrame:NSZeroRect];
    if (self) _tintColor = [coder decodeObjectForKey:@"tintColor"];
    return self;
}
- (void)dealloc { _tintColor = nil; }
@end
