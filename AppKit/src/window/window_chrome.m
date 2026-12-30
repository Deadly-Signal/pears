// SPDX-License-Identifier: MIT
#import "window_chrome.h"
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#include <math.h>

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
        CGContextSetRGBFillColor(context, 0.12, 0.12, 0.13, 0.92);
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

int pears_window_chrome_button_at_point(NSWindow *window, NSPoint point)
{
    if (window == nil ||
        (window.styleMask & NSWindowStyleMaskTitled) == 0 ||
        !isfinite(point.x) || !isfinite(point.y))
        return -1;

    NSRect frame = window.frame;
    double titlebarHeight = fmin(30.0, NSHeight(frame));
    if (NSWidth(frame) < 58.0 || point.y < NSHeight(frame) - titlebarHeight ||
        point.y > NSHeight(frame))
        return -1;

    double centerY = NSHeight(frame) - titlebarHeight * 0.5;
    static const double centers[] = {14.0, 31.0, 48.0};
    for (int button = 0; button < 3; button++) {
        double dx = point.x - centers[button];
        double dy = point.y - centerY;
        if (dx * dx + dy * dy <= 8.5 * 8.5)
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

    double titlebarHeight = fmin(30.0, height);
    CGRect titlebar = CGRectMake(0.0, height - titlebarHeight,
                                 width, titlebarHeight);
    CGContextSaveGState(context);
    CGContextClipToRect(context, titlebar);
    double alpha = window.titlebarAppearsTransparent ? 0.22 : 0.96;
    if (window.isKeyWindow) {
        CGContextSetRGBFillColor(context, 0.91, 0.92, 0.94, alpha);
    } else {
        CGContextSetRGBFillColor(context, 0.88, 0.89, 0.91, alpha);
    }
    CGContextFillRect(context, titlebar);

    double centerY = titlebar.origin.y + titlebar.size.height * 0.5;
    BOOL active = window.isKeyWindow;
    PearsFillTrafficLight(context, 14.0, centerY, 0.98, 0.27, 0.24,
                          active && hoveredButton == 0,
                          active && pressedButton == 0 && hoveredButton == 0, 0);
    PearsFillTrafficLight(context, 31.0, centerY, 1.0, 0.74, 0.19,
                          active && hoveredButton == 1,
                          active && pressedButton == 1 && hoveredButton == 1, 1);
    PearsFillTrafficLight(context, 48.0, centerY, 0.16, 0.78, 0.34,
                          active && hoveredButton == 2,
                          active && pressedButton == 2 && hoveredButton == 2, 2);
    PearsDrawWindowTitle(window, context, titlebar);

    CGContextSetRGBFillColor(context, 0.25, 0.26, 0.28, 0.20);
    CGContextFillRect(context, CGRectMake(0.0, titlebar.origin.y, width, 0.5));
    CGContextRestoreGState(context);
    return 0;
}
