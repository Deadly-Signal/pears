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
