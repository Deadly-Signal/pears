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

static BOOL NSGraphicsRectIsFinite(NSRect rect)
{
    return isfinite(rect.origin.x) && isfinite(rect.origin.y) &&
        isfinite(rect.size.width) && isfinite(rect.size.height);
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
    if (!NSGraphicsRectIsFinite(inRect) || !isfinite(amount)) {
        if (slice != NULL)
            *slice = NSZeroRect;
        if (remainder != NULL)
            *remainder = NSZeroRect;
        return;
    }
    amount = fmax(0.0, amount);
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

static void NSApplyContextRenderingState(CGContextRef context,
                                         NSGraphicsContext *graphicsContext)
{
    CGPoint phase = graphicsContext.patternPhase;
    CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
    CGContextSetShouldAntialias(context, graphicsContext.shouldAntialias != 0);
    CGContextSetInterpolationQuality(context,
        (CGInterpolationQuality)graphicsContext.imageInterpolation);
}

void NSRectFillUsingOperation(NSRect rect, NSCompositingOperation operation)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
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

void NSRectFillList(const NSRect *rects, NSInteger count)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || rects == NULL || count <= 0)
        return;
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(
        (NSCompositingOperation)graphicsContext.compositingOperation));
    CGPoint phase = graphicsContext.patternPhase;
    CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
    for (NSInteger index = 0; index < count; index++) {
        if (NSGraphicsRectIsFinite(rects[index]) &&
            rects[index].size.width > 0.0 && rects[index].size.height > 0.0)
            CGContextFillRect(context, rects[index]);
    }
    CGContextRestoreGState(context);
}

void NSFrameRect(NSRect rect)
{
    NSFrameRectWithWidth(rect, 1.0);
}

void NSFrameRectWithWidth(NSRect rect, CGFloat width)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) ||
        !isfinite(width) || width <= 0.0) return;
    CGContextSaveGState(context);
    CGContextSetPatternPhase(context, CGSizeMake(graphicsContext.patternPhase.x,
                                                  graphicsContext.patternPhase.y));
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(
        graphicsContext.compositingOperation));
    CGContextSetLineWidth(context, width);
    CGContextStrokeRect(context, rect);
    CGContextRestoreGState(context);
}

void NSDrawFocusRing(NSRect rect)
{
    NSDrawFocusRingWithWidth(rect, 3.0, 0.45);
}

void NSDrawFocusRingWithWidth(NSRect rect, CGFloat width, double fraction)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) ||
        !isfinite(width) || width <= 0.0 || !isfinite(fraction) ||
        fraction <= 0.0 || rect.size.width == 0.0 || rect.size.height == 0.0)
        return;
    rect = NSStandardizeRect(rect);
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, kCGBlendModeNormal);
    CGContextSetAlpha(context, fraction > 1.0 ? 1.0 : fraction);
    CGContextSetLineWidth(context, width);
    CGContextSetLineJoin(context, kCGLineJoinRound);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGContextStrokeRect(context, NSInsetRect(rect, width * 0.5, width * 0.5));
    CGContextRestoreGState(context);
}

void NSDrawRoundedRect(NSRect rect, CGFloat radius, NSCompositingOperation operation)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) || !isfinite(radius) ||
        rect.size.width == 0.0 || rect.size.height == 0.0)
        return;
    rect = NSStandardizeRect(rect);
    CGFloat limit = fmin(fabs(rect.size.width), fabs(rect.size.height)) * 0.5;
    radius = fmin(fmax(radius, 0.0), limit);
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGPoint phase = graphicsContext.patternPhase;
    CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
    rect = NSStandardizeRect(rect);
    CGPathRef path = CGPathCreateWithRoundedRect(rect, radius, radius, NULL);
    if (path == NULL) {
        CGContextRestoreGState(context);
        return;
    }
    CGContextAddPath(context, path);
    CGContextFillPath(context);
    CGPathRelease(path);
    CGContextRestoreGState(context);
}

void NSRectClipRounded(NSRect rect, CGFloat radius)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) || !isfinite(radius) ||
        rect.size.width == 0.0 || rect.size.height == 0.0)
        return;
    rect = NSStandardizeRect(rect);
    CGFloat limit = fmin(rect.size.width, rect.size.height) * 0.5;
    radius = fmin(fmax(radius, 0.0), limit);
    CGPathRef path = CGPathCreateWithRoundedRect(rect, radius, radius, NULL);
    if (path == NULL)
        return;
    CGContextAddPath(context, path);
    CGContextClip(context);
    CGPathRelease(path);
}

void NSFrameRoundedRect(NSRect rect, CGFloat radius, CGFloat width,
                        NSCompositingOperation operation)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || !NSGraphicsRectIsFinite(rect) ||
        !isfinite(radius) || !isfinite(width) ||
        width <= 0.0 || NSIsEmptyRect(rect))
        return;
    rect = NSStandardizeRect(rect);
    CGFloat limit = fmin(rect.size.width, rect.size.height) * 0.5;
    radius = fmin(fmax(radius, 0.0), limit);
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGContextSetPatternPhase(context, CGSizeMake(graphicsContext.patternPhase.x,
                                                  graphicsContext.patternPhase.y));
    CGContextSetLineWidth(context, width);
    CGPathRef path = CGPathCreateWithRoundedRect(
        NSInsetRect(rect, width * 0.5, width * 0.5),
        fmax(0.0, radius - width * 0.5), fmax(0.0, radius - width * 0.5), NULL);
    if (path == NULL) {
        CGContextRestoreGState(context);
        return;
    }
    CGContextAddPath(context, path);
    CGContextStrokePath(context);
    CGPathRelease(path);
    CGContextRestoreGState(context);
}

void NSDrawImage(NSRect rect, CGImageRef image, NSCompositingOperation operation,
                 double fraction)
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || image == NULL || !NSGraphicsRectIsFinite(rect) ||
        rect.size.width == 0.0 || rect.size.height == 0.0 ||
        !isfinite(fraction) || fraction <= 0.0)
        return;
    rect = NSStandardizeRect(rect);
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGContextSetAlpha(context, fraction > 1.0 ? 1.0 : fraction);
    NSApplyContextRenderingState(context, graphicsContext);
    if (graphicsContext.isFlipped) {
        CGContextTranslateCTM(context, 0.0,
                              2.0 * rect.origin.y + rect.size.height);
        CGContextScaleCTM(context, 1.0, -1.0);
    }
    CGContextDrawImage(context, rect, image);
    CGContextRestoreGState(context);
}

void NSDrawNinePartImage(NSRect rect, CGImageRef image, CGFloat left,
                         CGFloat right, CGFloat top, CGFloat bottom,
                         NSCompositingOperation operation, double fraction)
{
    if (image == NULL || !NSGraphicsRectIsFinite(rect) ||
        !isfinite(left) || !isfinite(right) ||
        !isfinite(top) || !isfinite(bottom) || left < 0.0 || right < 0.0 ||
        top < 0.0 || bottom < 0.0 || !isfinite(fraction) || fraction <= 0.0)
        return;
    rect = NSStandardizeRect(rect);
    CGFloat sourceWidth = (CGFloat)CGImageGetWidth(image);
    CGFloat sourceHeight = (CGFloat)CGImageGetHeight(image);
    if (sourceWidth <= 0.0 || sourceHeight <= 0.0 ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;
    left = fmin(left, fmin(sourceWidth * 0.5, rect.size.width * 0.5));
    right = fmin(right, fmin(sourceWidth - left, rect.size.width - left));
    top = fmin(top, fmin(sourceHeight * 0.5, rect.size.height * 0.5));
    bottom = fmin(bottom, fmin(sourceHeight - top, rect.size.height - top));
    CGFloat sx[] = { 0.0, left, sourceWidth - right, sourceWidth };
    CGFloat sy[] = { 0.0, top, sourceHeight - bottom, sourceHeight };
    CGFloat dx[] = { rect.origin.x, rect.origin.x + left,
                     rect.origin.x + rect.size.width - right,
                     rect.origin.x + rect.size.width };
    CGFloat dy[] = { rect.origin.y, rect.origin.y + top,
                     rect.origin.y + rect.size.height - bottom,
                     rect.origin.y + rect.size.height };
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL)
        return;
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGContextSetAlpha(context, fraction > 1.0 ? 1.0 : fraction);
    NSApplyContextRenderingState(context, graphicsContext);
    if (graphicsContext.isFlipped) {
        CGContextTranslateCTM(context, 0.0,
                              2.0 * rect.origin.y + rect.size.height);
        CGContextScaleCTM(context, 1.0, -1.0);
    }
    for (NSUInteger row = 0; row < 3; row++) {
        for (NSUInteger column = 0; column < 3; column++) {
            CGFloat sw = sx[column + 1] - sx[column];
            CGFloat sh = sy[row + 1] - sy[row];
            CGFloat dw = dx[column + 1] - dx[column];
            CGFloat dh = dy[row + 1] - dy[row];
            if (sw <= 0.0 || sh <= 0.0 || dw <= 0.0 || dh <= 0.0)
                continue;
            CGImageRef part = CGImageCreateWithImageInRect(
                image, CGRectMake(sx[column], sy[row], sw, sh));
            if (part != NULL) {
                CGContextDrawImage(context,
                    CGRectMake(dx[column], dy[row], dw, dh), part);
                CGImageRelease(part);
            }
        }
    }
    CGContextRestoreGState(context);
}

void NSRectClip(NSRect rect)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL && NSGraphicsRectIsFinite(rect) &&
        rect.size.width != 0.0 && rect.size.height != 0.0)
        CGContextClipToRect(context, rect);
}

void NSRectClipList(const NSRect *rects, NSInteger count)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL || rects == NULL || count <= 0)
        return;

    CGContextBeginPath(context);
    for (NSInteger index = 0; index < count; index++) {
        if (NSGraphicsRectIsFinite(rects[index]) &&
            rects[index].size.width > 0.0 && rects[index].size.height > 0.0)
            CGContextAddRect(context, rects[index]);
    }
    CGContextClip(context);
}
