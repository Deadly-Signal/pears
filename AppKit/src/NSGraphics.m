// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>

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

    // Negative dimensions cannot be divided consistently. Keep the input
    // intact and return an empty slice rather than creating inverted geometry.
    if (amount < 0 || inRect.size.width < 0 || inRect.size.height < 0) {
        if (slice != NULL)
            *slice = dividedSlice;
        if (remainder != NULL)
            *remainder = dividedRemainder;
        return;
    }

    switch (edge) {
    case NSMinXEdge:
        amount = amount > inRect.size.width ? inRect.size.width : amount;
        dividedSlice = NSMakeRect(inRect.origin.x, inRect.origin.y,
                                  amount, inRect.size.height);
        dividedRemainder.origin.x += amount;
        dividedRemainder.size.width -= amount;
        break;
    case NSMaxXEdge:
        amount = amount > inRect.size.width ? inRect.size.width : amount;
        dividedSlice = NSMakeRect(inRect.origin.x + inRect.size.width - amount,
                                  inRect.origin.y, amount, inRect.size.height);
        dividedRemainder.size.width -= amount;
        break;
    case NSMinYEdge:
        amount = amount > inRect.size.height ? inRect.size.height : amount;
        dividedSlice = NSMakeRect(inRect.origin.x, inRect.origin.y,
                                  inRect.size.width, amount);
        dividedRemainder.origin.y += amount;
        dividedRemainder.size.height -= amount;
        break;
    case NSMaxYEdge:
        amount = amount > inRect.size.height ? inRect.size.height : amount;
        dividedSlice = NSMakeRect(inRect.origin.x,
                                  inRect.origin.y + inRect.size.height - amount,
                                  inRect.size.width, amount);
        dividedRemainder.size.height -= amount;
        break;
    default:
        // TODO: Confirm Tahoe behavior for invalid NSRectEdge values.
        dividedRemainder = inRect;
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
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;

    CGContextSaveGState(context);
    CGContextSetBlendMode(context, NSBlendModeForCompositingOperation(operation));
    CGContextFillRect(context, rect);
    CGContextRestoreGState(context);
}
