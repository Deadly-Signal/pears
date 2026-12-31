// SPDX-License-Identifier: MIT
#import <AppKit/NSTokenAttachment.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSString.h>

@implementation NSTokenAttachmentCell

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _tacFlags._needsSeparator = 1;
    return self;
}
- (NSUInteger)tokenStyle { return _tacFlags._style; }
- (void)setTokenStyle:(NSUInteger)value
{
    _tacFlags._style = (unsigned int)(value & 0xf);
    [self _invalidateControlView];
}
- (void)_invalidateControlView { [self.controlView setNeedsDisplay:YES]; }
- (BOOL)isSelected { return _tacFlags._selected; }
- (BOOL)alwaysShowBackground { return _tacFlags._style == 2; }
- (BOOL)neverShowSeparator { return !_tacFlags._needsSeparator; }
- (id)representedObject { return _tokenRepresentedObject; }
- (void)setRepresentedObject:(id)value
{
    _tokenRepresentedObject = value;
    [self _invalidateControlView];
}
- (BOOL)isEnabled { return [super isEnabled]; }
- (NSSize)cellSize
{
    id value = [_tokenRepresentedObject respondsToSelector:@selector(description)] ?
        [_tokenRepresentedObject description] : @"";
    double width = 18.0 + (double)[value length] * 7.0;
    if (width < 24.0) width = 24.0;
    if (width > 240.0) width = 240.0;
    return NSMakeSize(width, 20.0);
}
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    NSSize size = [self cellSize];
    size.width = size.width < bounds.size.width ? size.width : bounds.size.width;
    return size;
}
- (NSRect)drawingRectForBounds:(NSRect)bounds
{
    return NSInsetRect(bounds, 4.0, 2.0);
}
- (NSRect)titleRectForBounds:(NSRect)bounds
{
    return NSInsetRect(bounds, 8.0, 2.0);
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    [self drawTokenWithFrame:frame inView:view];
}
- (void)drawTokenWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    if (_tacFlags._style != 0 || _tacFlags._selected) {
        [[NSColor selectedControlColor] setFill];
        NSRectFill(frame);
    }
    NSString *title = [_tokenRepresentedObject respondsToSelector:@selector(description)] ?
        [_tokenRepresentedObject description] : @"";
    [super setStringValue:title ?: @""];
    [super drawInteriorWithFrame:[self titleRectForBounds:frame] inView:view];
}
@end
