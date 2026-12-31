// SPDX-License-Identifier: MIT
#import "window_chrome.h"
#import <AppKit/NSColor.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static double PearsChromeBackingScale(NSWindow *window)
{
    double scale = window.screen.backingScaleFactor;
    return isfinite(scale) && scale > 0.0 ? scale : 1.0;
}

static double PearsChromePixelAlignedValue(NSWindow *window, double value)
{
    return round(value * PearsChromeBackingScale(window)) /
        PearsChromeBackingScale(window);
}

double pears_window_chrome_titlebar_height(NSWindow *window, double height)
{
    if (window == nil || !isfinite(height) || height <= 0.0 ||
        (window.styleMask & NSWindowStyleMaskTitled) == 0)
        return 0.0;
    // Titlebar metrics are points, while the backing surface is rasterized in
    // display pixels. Round upward to a whole backing pixel so clipping and
    // titlebar hit testing cannot leave a one-pixel gap.
    double logicalHeight = fmin(30.0, height);
    double scale = PearsChromeBackingScale(window);
    double backingHeight = ceil(logicalHeight * scale - 1e-9);
    return fmin(height, backingHeight / scale);
}

static BOOL PearsWindowUsesDarkAppearance(NSWindow *window)
{
    SEL selector = sel_registerName("effectiveAppearance");
    if (![window respondsToSelector:selector])
        return NO;
    id appearance = ((id (*)(id, SEL))objc_msgSend)(window, selector);
    SEL nameSelector = sel_registerName("name");
    if (![appearance respondsToSelector:nameSelector])
        return NO;
    id name = ((id (*)(id, SEL))objc_msgSend)(appearance, nameSelector);
    SEL equalitySelector = @selector(isEqualToString:);
    if (![name respondsToSelector:equalitySelector])
        return NO;
    return ((BOOL (*)(id, SEL, id))objc_msgSend)(name, equalitySelector,
        @"NSAppearanceNameDarkAqua") ||
        ((BOOL (*)(id, SEL, id))objc_msgSend)(name, equalitySelector,
        @"NSAppearanceNameVibrantDark");
}

static void PearsSetSemanticFillColor(NSWindow *window, CGContextRef context,
                                      NSString *name, NSString *inactiveName,
                                      NSColor *fallback, double alpha)
{
    // Named semantic colors are dynamic and resolve in the current drawing
    // appearance. Inactive chrome uses the subdued semantic foreground.
    NSString *selectedName = window.isKeyWindow ? name : inactiveName;
    NSColor *color = selectedName != nil ? [NSColor colorNamed:selectedName] : nil;
    if (color == nil)
        color = [NSColor colorNamed:name];
    if (color == nil)
        color = fallback;
    double red = color.redComponent;
    double green = color.greenComponent;
    double blue = color.blueComponent;
    if (!isfinite(red) || !isfinite(green) || !isfinite(blue)) {
        red = green = blue = 0.5;
    }
    CGContextSetRGBFillColor(context, red, green, blue, alpha);
}

static void PearsFillTrafficLight(CGContextRef context, double centerX,
                                  double centerY, double red, double green,
                                  double blue, BOOL highlighted, BOOL pressed,
                                  int button)
{
    double radius = highlighted ? 6.0 : 5.5;
    CGContextSetRGBFillColor(context, 0.0, 0.0, 0.0, 0.16);
    CGContextFillEllipseInRect(context,
        CGRectMake(centerX - radius - 0.5, centerY - radius - 0.5,
                   (radius + 0.5) * 2.0, (radius + 0.5) * 2.0));
    double shade = pressed ? 0.78 : 1.0;
    CGContextSetRGBFillColor(context, red * shade, green * shade,
                             blue * shade, 1.0);
    CGContextFillEllipseInRect(context,
        CGRectMake(centerX - radius, centerY - radius,
                   radius * 2.0, radius * 2.0));

    if (!highlighted)
        return;

    CGContextSetRGBStrokeColor(context, button == 0 ? 0.30 : 0.17,
                               button == 1 ? 0.26 : 0.22,
                               button == 2 ? 0.24 : 0.20, 0.92);
    CGContextSetLineWidth(context, 1.15);
    double mark = 2.4;
    if (button == 0) {
        CGContextMoveToPoint(context, centerX - mark, centerY - mark);
        CGContextAddLineToPoint(context, centerX + mark, centerY + mark);
        CGContextMoveToPoint(context, centerX - mark, centerY + mark);
        CGContextAddLineToPoint(context, centerX + mark, centerY - mark);
    } else if (button == 1) {
        CGContextMoveToPoint(context, centerX - mark, centerY);
        CGContextAddLineToPoint(context, centerX + mark, centerY);
    } else {
        CGContextMoveToPoint(context, centerX - mark, centerY);
        CGContextAddLineToPoint(context, centerX + mark, centerY);
        CGContextMoveToPoint(context, centerX, centerY - mark);
        CGContextAddLineToPoint(context, centerX, centerY + mark);
    }
    CGContextStrokePath(context);
}

static void PearsDrawWindowTitle(NSWindow *window, CGContextRef context,
                                 CGRect titlebar)
{
    BOOL titleIsVisible = window.titleVisibility == NSWindowTitleVisible ||
        (window.titleVisibility == NSWindowTitleHiddenWhenActive &&
         !window.isKeyWindow);
    NSString *title = titleIsVisible ? window.title : @"";
    if (title.length == 0 || titlebar.size.width < 88.0)
        return;

    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font,
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:title attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    if (line != NULL) {
        PearsSetSemanticFillColor(window, context, @"labelColor",
                                  @"secondaryLabelColor",
                                  [NSColor controlTextColor], 0.92);
        double textWidth = CTLineGetTypographicBounds(line, NULL, NULL, NULL);
        double x = fmax(58.0, (titlebar.size.width - textWidth) * 0.5);
        double right = titlebar.size.width - 8.0;
        if (x + textWidth > right)
            x = fmax(58.0, right - textWidth);
        CGContextSetTextPosition(context, x, titlebar.origin.y + 8.0);
        CTLineDraw(line, context);
        CFRelease(line);
    }
    CFRelease(font);
}

NSRect pears_window_chrome_button_frame(NSWindow *window, int button)
{
    if (window == nil || button < 0 || button > 2 ||
        (window.styleMask & NSWindowStyleMaskTitled) == 0)
        return NSZeroRect;
    NSRect frame = window.frame;
    double titlebarHeight =
        pears_window_chrome_titlebar_height(window, NSHeight(frame));
    // Tahoe's measured traffic-light centers remain fixed to the leading edge;
    // toolbar content is laid out below this titlebar by NSWindow.
    static const double centers[] = {14.0, 31.0, 48.0};
    double centerY = PearsChromePixelAlignedValue(window,
        NSHeight(frame) - titlebarHeight * 0.5);
    double size = 17.0;
    double originX = PearsChromePixelAlignedValue(window, centers[button] - size * 0.5);
    double originY = PearsChromePixelAlignedValue(window, centerY - size * 0.5);
    return NSMakeRect(originX, originY, size, size);
}

int pears_window_chrome_button_at_point(NSWindow *window, NSPoint point)
{
    if (window == nil ||
        (window.styleMask & NSWindowStyleMaskTitled) == 0 ||
        !isfinite(point.x) || !isfinite(point.y))
        return -1;

    NSRect frame = window.frame;
    double titlebarHeight =
        pears_window_chrome_titlebar_height(window, NSHeight(frame));
    if (NSWidth(frame) < 58.0 || point.y < NSHeight(frame) - titlebarHeight ||
        point.y >= NSHeight(frame))
        return -1;

    for (int button = 0; button < 3; button++) {
        NSRect buttonFrame = pears_window_chrome_button_frame(window, button);
        if (point.x >= NSMinX(buttonFrame) && point.x < NSMaxX(buttonFrame) &&
            point.y >= NSMinY(buttonFrame) && point.y < NSMaxY(buttonFrame))
            return button;
    }
    return -1;
}

int pears_draw_window_chrome(NSWindow *window, CGContextRef context,
                             double width, double height,
                             int hoveredButton, int pressedButton)
{
    if (window == nil || context == NULL || !isfinite(width) ||
        !isfinite(height) || width <= 0.0 || height <= 0.0)
        return -1;
    if ((window.styleMask & NSWindowStyleMaskTitled) == 0)
        return 0;

    double titlebarHeight = pears_window_chrome_titlebar_height(window, height);
    CGRect titlebar = CGRectMake(0.0, height - titlebarHeight,
                                 width, titlebarHeight);
    CGContextSaveGState(context);
    CGContextClipToRect(context, titlebar);
    BOOL dark = PearsWindowUsesDarkAppearance(window);
    double alpha = window.titlebarAppearsTransparent ? 0.22 : 0.96;
    PearsSetSemanticFillColor(window, context, @"windowBackgroundColor",
                              @"underPageBackgroundColor",
                              [NSColor windowBackgroundColor], alpha);
    CGContextFillRect(context, titlebar);

    double scale = PearsChromeBackingScale(window);
    double centerY = round((titlebar.origin.y +
                            titlebar.size.height * 0.5) * scale) / scale;
    BOOL active = window.isKeyWindow;
    PearsFillTrafficLight(context, PearsChromePixelAlignedValue(window, 14.0),
                          centerY, 0.98, 0.27, 0.24,
                          active && hoveredButton == 0,
                          active && pressedButton == 0 && hoveredButton == 0, 0);
    PearsFillTrafficLight(context, PearsChromePixelAlignedValue(window, 31.0),
                          centerY, 1.0, 0.74, 0.19,
                          active && hoveredButton == 1,
                          active && pressedButton == 1 && hoveredButton == 1, 1);
    PearsFillTrafficLight(context, PearsChromePixelAlignedValue(window, 48.0),
                          centerY, 0.16, 0.78, 0.34,
                          active && hoveredButton == 2,
                          active && pressedButton == 2 && hoveredButton == 2, 2);
    PearsDrawWindowTitle(window, context, titlebar);

    double separator = dark ? 0.8 : 0.12;
    CGContextSetRGBFillColor(context, separator, separator, separator, active ? 0.20 : 0.10);
    CGContextFillRect(context, CGRectMake(0.0, titlebar.origin.y, width, 0.5));
    CGContextRestoreGState(context);
    return 0;
}
