// SPDX-License-Identifier: MIT
#import <AppKit/NSPopoverFrame.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSValue.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#include <math.h>
#include <stdlib.h>

static char NSPopoverFrameStateKey;
static char NSPopoverFrameRange1Key;
static char NSPopoverFrameRange2Key;
typedef struct {
    unsigned long long edge;
    NSSize anchorSize;
    NSEdgeInsets inset;
    NSPoint anchorPoint;
} NSPopoverFrameState;

static NSPopoverFrameState *NSPopoverFrameGetState(NSPopoverFrame *frame, BOOL create)
{
    NSValue *value = objc_getAssociatedObject(frame, &NSPopoverFrameStateKey);
    if (value == nil && create) {
        NSPopoverFrameState initial = {0};
        value = [NSValue valueWithBytes:&initial objCType:@encode(NSPopoverFrameState)];
        objc_setAssociatedObject(frame, &NSPopoverFrameStateKey, value,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (value == nil)
        return NULL;
    NSPopoverFrameState *state = calloc(1, sizeof(*state));
    if (state != NULL)
        [value getValue:state];
    return state;
}

static void NSPopoverFrameSetState(NSPopoverFrame *frame, NSPopoverFrameState *state)
{
    if (state != NULL) {
        NSValue *value = [NSValue valueWithBytes:state objCType:@encode(NSPopoverFrameState)];
        objc_setAssociatedObject(frame, &NSPopoverFrameStateKey, value,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        free(state);
    }
}

@implementation NSPopoverFrame
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        self.material = NSVisualEffectMaterialPopover;
        self.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        (void)NSPopoverFrameGetState(self, YES);
    }
    return self;
}
- (unsigned long long)anchorEdge { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); unsigned long long v = s->edge; free(s); return v; }
- (void)setAnchorEdge:(unsigned long long)v { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); s->edge = v; NSPopoverFrameSetState(self, s); [self setNeedsDisplay:YES]; }
- (NSSize)anchorSize { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); NSSize v = s->anchorSize; free(s); return v; }
- (void)setAnchorSize:(NSSize)v { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); s->anchorSize = v; NSPopoverFrameSetState(self, s); [self setNeedsDisplay:YES]; }
- (NSEdgeInsets)contentInset { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); NSEdgeInsets v = s->inset; free(s); return v; }
- (void)setContentInset:(NSEdgeInsets)v { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); s->inset = v; NSPopoverFrameSetState(self, s); [self setNeedsDisplay:YES]; }
- (NSPoint)anchorPoint { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); NSPoint v = s->anchorPoint; free(s); return v; }
- (void)setAnchorPoint:(NSPoint)v { NSPopoverFrameState *s = NSPopoverFrameGetState(self, YES); s->anchorPoint = v; NSPopoverFrameSetState(self, s); [self setNeedsDisplay:YES]; }
- (signed char)shouldInsetForAnchor { return _flags.shouldInsetForAnchor; }
- (void)setShouldInsetForAnchor:(signed char)v { _flags.shouldInsetForAnchor = v != 0; [self setNeedsDisplay:YES]; }
- (signed char)_wantsDragWindowAppearance { return _flags.wantsDragWindowAppearance; }
- (void)_setWantsDragWindowAppearance:(signed char)v { _flags.wantsDragWindowAppearance = v != 0; }
- (id)rangeOfInterest1 { return objc_getAssociatedObject(self, &NSPopoverFrameRange1Key); }
- (void)setRangeOfInterest1:(id)v { objc_setAssociatedObject(self, &NSPopoverFrameRange1Key, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)rangeOfInterest2 { return objc_getAssociatedObject(self, &NSPopoverFrameRange2Key); }
- (void)setRangeOfInterest2:(id)v { objc_setAssociatedObject(self, &NSPopoverFrameRange2Key, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)usesLayerMasking { return _usesLayerMasking; }
- (void)setUsesLayerMasking:(signed char)v { _usesLayerMasking = v != 0; [self setNeedsDisplay:YES]; }
- (signed char)hasFullSizeContent { return _hasFullSizeContent; }
- (void)setHasFullSizeContent:(signed char)v { _hasFullSizeContent = v != 0; [self setNeedsDisplay:YES]; }
+ (NSRect)contentRectForFrameRect:(NSRect)r appearance:(id)a anchorSize:(NSSize)s contentInset:(NSEdgeInsets)i
{ (void)a; (void)s; return NSMakeRect(r.origin.x + i.left, r.origin.y + i.bottom, fmax(0, r.size.width-i.left-i.right), fmax(0, r.size.height-i.top-i.bottom)); }
+ (NSRect)frameRectForContentRect:(NSRect)r appearance:(id)a anchorSize:(NSSize)s contentInset:(NSEdgeInsets)i
{ (void)a; (void)s; return NSMakeRect(r.origin.x-i.left, r.origin.y-i.bottom, r.size.width+i.left+i.right, r.size.height+i.top+i.bottom); }
- (void)drawRect:(NSRect)rect
{
    (void)rect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL) return;
    NSRect b = self.bounds;
    CGContextSaveGState(context);
    CGContextSetRGBFillColor(context, 0.95, 0.95, 0.97, 0.98);
    CGContextFillRect(context, b);
    CGContextSetRGBStrokeColor(context, 0.35, 0.35, 0.38, 0.45);
    CGContextSetLineWidth(context, 1.0);
    CGContextStrokeRect(context, CGRectMake(b.origin.x+0.5,b.origin.y+0.5,fmax(0,b.size.width-1),fmax(0,b.size.height-1)));
    CGContextRestoreGState(context);
}
@end
