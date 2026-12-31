// SPDX-License-Identifier: MIT
#import <AppKit/NSPopoverColorWell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSBezierPath.h>
#import <objc/runtime.h>

static char NSPopoverColorWellRendererKey;

@implementation NSPopoverColorWell

- (void)_commonInit
{
    _flags._emptyEnabled = 1;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        [self _commonInit];
    return self;
}

- (NSColor *)color { return [super color]; }
- (void)setColor:(NSColor *)color { [super setColor:color]; }

+ (NSColor *)emptyColor { return [NSColor clearColor]; }
+ (NSColor *)nullColor { return nil; }

- (signed char)hasNoSelection { return _flags._noSelection != 0; }
- (void)setHasNoSelection:(signed char)value
{
    _flags._noSelection = value != 0;
    [self setNeedsDisplay:YES];
}

- (signed char)isEmptyColorEnabled { return _flags._emptyEnabled != 0; }
- (signed char)emptyColorEnabled { return self.isEmptyColorEnabled; }
- (void)setEmptyColorEnabled:(signed char)value
{
    _flags._emptyEnabled = value != 0;
    [self setNeedsDisplay:YES];
}

- (id)afterRenderer { return objc_getAssociatedObject(self, &NSPopoverColorWellRendererKey); }
- (void)setAfterRenderer:(id)renderer
{
    objc_setAssociatedObject(self, &NSPopoverColorWellRendererKey, renderer,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

+ (void)drawEmptyColorSwatchInRect:(NSRect)rect enabled:(signed char)enabled
{
    NSColor *base = enabled ? [NSColor whiteColor] : [NSColor lightGrayColor];
    [base setFill];
    NSRectFill(rect);
    [[NSColor grayColor] setStroke];
    NSFrameRect(rect);
    [[NSColor redColor] setStroke];
    NSBezierPath *line = [NSBezierPath bezierPath];
    [line moveToPoint:NSMakePoint(NSMinX(rect), NSMinY(rect))];
    [line lineToPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect))];
    [line stroke];
}

- (void)drawRect:(NSRect)rect
{
    (void)rect;
    if (_flags._noSelection) {
        [[NSColor clearColor] setFill];
        NSRectFill(self.bounds);
    } else if (self.color == nil && _flags._emptyEnabled) {
        [[self class] drawEmptyColorSwatchInRect:self.bounds enabled:1];
    } else {
        [super drawRect:rect];
    }
    id renderer = self.afterRenderer;
    if (renderer != nil)
        ((void (^)(NSPopoverColorWell *))renderer)(self);
}

- (void)performClick:(id)sender
{
    if (!self.isEnabled)
        return;
    if (_flags._noSelection) {
        _flags._noSelection = 0;
        [self setNeedsDisplay:YES];
    }
    [super performClick:sender];
}

- (void)mouseDown:(id)event
{
    if (_flags._noSelection)
        _flags._noSelection = 0;
    [super mouseDown:event];
}

- (void)popoverWillClose:(NSPopover *)popover { (void)popover; }
@end
