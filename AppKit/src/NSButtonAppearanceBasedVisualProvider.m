// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonAppearanceBasedVisualProvider.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <objc/message.h>

@implementation NSButtonAppearanceBasedVisualProvider
+ (instancetype)visualProviderForButtonCell:(NSButtonCell *)cell
{
    NSButtonAppearanceBasedVisualProvider *provider = [[self alloc] init];
    provider.buttonCell = cell;
    return provider;
}
- (instancetype)init { return [super init]; }
- (NSButton *)button { return _button; }
- (NSButtonCell *)buttonCell { return _buttonCell; }
- (void)setButtonCell:(NSButtonCell *)cell { _buttonCell = cell; }
- (void)attachToButton:(NSButton *)button { _button = button; }
- (void)detach { _button = nil; }
- (void)layout { }
- (NSRect)imageRectForBounds:(NSRect)bounds coordinateSpace:(id)space
{
    (void)space;
    NSImage *image = [_buttonCell image];
    if (image == nil)
        return NSZeroRect;
    NSSize size = image.size;
    return NSMakeRect(bounds.origin.x + (bounds.size.width - size.width) * 0.5,
                      bounds.origin.y + (bounds.size.height - size.height) * 0.5,
                      size.width, size.height);
}
- (NSRect)titleRectForBounds:(NSRect)bounds coordinateSpace:(id)space
{
    (void)space;
    return bounds;
}
- (void)drawImage:(id)image withFrame:(NSRect)frame inView:(NSView *)view
{
    (void)view;
    if ([image respondsToSelector:@selector(drawInRect:)])
        ((void (*)(id, SEL, NSRect))objc_msgSend)(image, @selector(drawInRect:), frame);
}
- (void)drawBezelWithFrame:(NSRect)frame inView:(NSView *)view
{
    (void)frame;
    (void)view;
    // TODO: Resolve and render the CoreUI bezel variant from button configuration.
}
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    NSImage *image = [_buttonCell image];
    if (image != nil)
        [self drawImage:image withFrame:[self imageRectForBounds:frame coordinateSpace:view]
                  inView:view];
}
@end
