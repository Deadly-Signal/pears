// SPDX-License-Identifier: MIT
// Cross-link and runtime fixture for legacy AppKit text layout.
#import <AppKit/NSLayoutManager.h>
#import <AppKit/NSTextContainer.h>
#import <AppKit/NSTextStorage.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreText/CTFont.h>

int main(void)
{
    NSTextStorage *storage = [[NSTextStorage alloc] initWithString:@"A café — 日本語"];
    NSLayoutManager *manager = [[NSLayoutManager alloc] init];
    NSTextContainer *container = [[NSTextContainer alloc] initWithSize:NSMakeSize(150.0, 100.0)];
    [manager addTextContainer:container];
    [manager setTextStorage:storage];
    [manager ensureLayoutForTextContainer:container];

    if (container.layoutManager != manager || manager.textStorage != storage ||
        manager.numberOfGlyphs != storage.length)
        return 1;
    NSRange effective = NSMakeRange(0, 0);
    NSRect fragment = [manager lineFragmentRectForGlyphAtIndex:0 effectiveRange:&effective];
    NSRect used = [manager lineFragmentUsedRectForGlyphAtIndex:0 effectiveRange:&effective];
    if (NSIsEmptyRect(fragment) || NSIsEmptyRect(used))
        return 2;
    if ([manager characterIndexForGlyphAtIndex:2] != 2 ||
        [manager glyphRangeForTextContainer:container].length == 0)
        return 3;
    NSRect bounds = [manager boundingRectForGlyphRange:NSMakeRange(0, 3)
                                       inTextContainer:container];
    NSUInteger rectCount = 0;
    NSRect *rects = [manager rectArrayForGlyphRange:NSMakeRange(0, 3)
                            withinSelectedGlyphRange:NSMakeRange(1, 1)
                                    inTextContainer:container rectCount:&rectCount];
    if (NSIsEmptyRect(bounds) || rectCount == 0 || rects == NULL)
        return 4;
    free(rects);

    [manager setTemporaryAttributes:@{ @"fixture": @YES }
                  forCharacterRange:NSMakeRange(1, 2)];
    if (![manager temporaryAttribute:@"fixture" atCharacterIndex:1 effectiveRange:&effective])
        return 5;
    CGFloat fraction = 0.0;
    NSUInteger hit = [manager glyphIndexForPoint:NSMakePoint(used.origin.x + 1.0,
                                                              used.origin.y + 1.0)
                                  inTextContainer:container
                   fractionOfDistanceThroughGlyph:&fraction];
    if (hit >= manager.numberOfGlyphs || fraction < 0.0 || fraction > 1.0)
        return 6;

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, 200, 120, 8, 0, colorSpace,
                                                  kCGImageAlphaPremultipliedLast);
    if (context == NULL) {
        CGColorSpaceRelease(colorSpace);
        return 7;
    }
    NSGraphicsContext *graphics = [NSGraphicsContext graphicsContextWithCGContext:context
                                                                          flipped:NO];
    [NSGraphicsContext setCurrentContext:graphics];
    [manager drawGlyphsForGlyphRange:NSMakeRange(0, manager.numberOfGlyphs)
                              atPoint:NSZeroPoint];
    [NSGraphicsContext setCurrentContext:nil];
    CGContextRelease(context);
    CGColorSpaceRelease(colorSpace);
    [manager removeTextContainerAtIndex:0];
    return 0;
}
