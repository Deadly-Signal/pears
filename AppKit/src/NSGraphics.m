// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGImage.h>
#import <math.h>

static CGFloat NSRectMinX(NSRect rect)
{
    return rect.size.width < 0 ? rect.origin.x + rect.size.width : rect.origin.x;
}

static CGFloat NSRectMaxX(NSRect rect)
{
    return rect.size.width < 0 ? rect.origin.x : rect.origin.x + rect.size.width;
}

static CGFloat NSRectMinY(NSRect rect)
{
    return rect.size.height < 0 ? rect.origin.y + rect.size.height : rect.origin.y;
}

static CGFloat NSRectMaxY(NSRect rect)
{
    return rect.size.height < 0 ? rect.origin.y : rect.origin.y + rect.size.height;
}

NSRect NSStandardizeRect(NSRect rect)
{
    CGFloat minX = NSRectMinX(rect);
    CGFloat minY = NSRectMinY(rect);
    return NSMakeRect(minX, minY, NSRectMaxX(rect) - minX,
                      NSRectMaxY(rect) - minY);
}

NSRect NSIntersectionRect(NSRect aRect, NSRect bRect)
{
    NSRect result = NSZeroRect;
    (void)_NSRectIntersection(aRect, bRect, &result);
    return result;
}

NSRect NSUnionRect(NSRect aRect, NSRect bRect)
{
    if (NSIsEmptyRect(aRect))
        return bRect;
    if (NSIsEmptyRect(bRect))
        return aRect;

    CGFloat minX = NSRectMinX(aRect) < NSRectMinX(bRect)
        ? NSRectMinX(aRect) : NSRectMinX(bRect);
    CGFloat minY = NSRectMinY(aRect) < NSRectMinY(bRect)
        ? NSRectMinY(aRect) : NSRectMinY(bRect);
    CGFloat maxX = NSRectMaxX(aRect) > NSRectMaxX(bRect)
        ? NSRectMaxX(aRect) : NSRectMaxX(bRect);
    CGFloat maxY = NSRectMaxY(aRect) > NSRectMaxY(bRect)
        ? NSRectMaxY(aRect) : NSRectMaxY(bRect);
    return NSMakeRect(minX, minY, maxX - minX, maxY - minY);
}

NSRect NSInsetRect(NSRect aRect, CGFloat dX, CGFloat dY)
{
    return NSMakeRect(aRect.origin.x + dX, aRect.origin.y + dY,
                      aRect.size.width - 2 * dX,
                      aRect.size.height - 2 * dY);
}

NSRect NSOffsetRect(NSRect aRect, CGFloat dX, CGFloat dY)
{
    aRect.origin.x += dX;
    aRect.origin.y += dY;
    return aRect;
}

void NSDivideRect(NSRect inRect, NSRect *slice, NSRect *remainder,
                  CGFloat amount, NSRectEdge edge)
{
    NSRect dividedSlice = NSZeroRect;
    NSRect dividedRemainder = inRect;

    switch (edge) {
    case NSMinXEdge:
    case NSMaxXEdge:
        amount = amount < inRect.size.width ? amount : inRect.size.width;
        dividedSlice.size.width = amount;
        dividedRemainder.size.width -= amount;
        if (edge == NSMinXEdge) {
            dividedSlice.origin.x = inRect.origin.x;
            dividedSlice.origin.y = inRect.origin.y;
            dividedSlice.size.height = inRect.size.height;
            dividedRemainder.origin.x += amount;
        } else {
            dividedSlice.origin.x = inRect.origin.x + inRect.size.width - amount;
            dividedSlice.origin.y = inRect.origin.y;
            dividedSlice.size.height = inRect.size.height;
        }
        break;
    default:
        // Tahoe's implementation treats every edge other than NSMinXEdge and
        // NSMaxXEdge as a vertical division; only NSMinYEdge selects the
        // minimum-y side, with all other values selecting the maximum-y side.
        amount = amount < inRect.size.height ? amount : inRect.size.height;
        dividedSlice.size.height = amount;
        dividedRemainder.size.height -= amount;
        if (edge == NSMinYEdge) {
            dividedSlice.origin.x = inRect.origin.x;
            dividedSlice.origin.y = inRect.origin.y;
            dividedSlice.size.width = inRect.size.width;
            dividedRemainder.origin.y += amount;
        } else {
            dividedSlice.origin.x = inRect.origin.x;
            dividedSlice.origin.y = inRect.origin.y + inRect.size.height - amount;
            dividedSlice.size.width = inRect.size.width;
        }
        break;
    }

    if (slice != NULL)
        *slice = dividedSlice;
    if (remainder != NULL)
        *remainder = dividedRemainder;
}

static CGBlendMode NSBlendModeForCompositingOperation(
    NSCompositingOperation operation)
{
    switch (operation) {
    case NSCompositeClear: return kCGBlendModeClear;
    case NSCompositeCopy: return kCGBlendModeCopy;
    case NSCompositeSourceOver: return kCGBlendModeNormal;
    case NSCompositeSourceIn: return kCGBlendModeSourceIn;
    case NSCompositeSourceOut: return kCGBlendModeSourceOut;
    case NSCompositeSourceAtop: return kCGBlendModeSourceAtop;
    case NSCompositeDestinationOver: return kCGBlendModeDestinationOver;
    case NSCompositeDestinationIn: return kCGBlendModeDestinationIn;
    case NSCompositeDestinationOut: return kCGBlendModeDestinationOut;
    case NSCompositeDestinationAtop: return kCGBlendModeDestinationAtop;
    case NSCompositeXOR: return kCGBlendModeXOR;
    case NSCompositePlusDarker: return kCGBlendModePlusDarker;
    case NSCompositePlusLighter: return kCGBlendModePlusLighter;
    default: return kCGBlendModeNormal;
    }
}

void NSRectFillUsingOperation(NSRect rect, NSCompositingOperation operation)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL)
        return;

    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGPoint phase = graphicsContext.patternPhase;
    CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
    CGContextFillRect(context, rect);
    CGContextRestoreGState(context);
}

void NSRectFill(NSRect rect)
{
    NSRectFillUsingOperation(rect, NSCompositeSourceOver);
}

void NSFrameRect(NSRect rect)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL) return;
    CGContextSaveGState(context);
    CGContextSetPatternPhase(context, CGSizeMake(graphicsContext.patternPhase.x,
                                                  graphicsContext.patternPhase.y));
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(
        graphicsContext.compositingOperation));
    CGContextStrokeRect(context, rect);
    CGContextRestoreGState(context);
}

void NSDrawImage(NSRect rect, CGImageRef image, NSCompositingOperation operation,
                 double fraction)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || image == NULL || !isfinite(fraction) || fraction <= 0.0)
        return;
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGContextSetAlpha(context, fraction > 1.0 ? 1.0 : fraction);
    CGContextSetShouldAntialias(context, graphicsContext.shouldAntialias != 0);
    CGContextSetInterpolationQuality(context, (CGInterpolationQuality)graphicsContext.imageInterpolation);
    CGContextDrawImage(context, rect, image);
    CGContextRestoreGState(context);
}

void NSRectClip(NSRect rect)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextClipToRect(context, rect);
}

void NSRectClipList(const NSRect *rects, NSInteger count)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL || rects == NULL || count <= 0)
        return;

    CGContextBeginPath(context);
    for (NSInteger index = 0; index < count; index++)
        CGContextAddRect(context, rects[index]);
    CGContextClip(context);
}
