// SPDX-License-Identifier: MIT
#import <AppKit/NSImageTextFieldCell.h>
#import <AppKit/NSImageCell.h>
#import <AppKit/NSGraphics.h>
#import <objc/runtime.h>
#import <math.h>

@implementation NSImageTextFieldCell

// TODO: Match Tahoe outline row metrics/expansion frames and source-list
// appearance after those outline-view metrics are exposed.
- (instancetype)init
{
    self = [super initTextCell:@""];
    if (self != nil)
        _imageCell = [[NSImageCell alloc] initImageCell:nil];
    return self;
}
- (NSImage *)image { return _imageCell.image; }
- (void)setImage:(NSImage *)image
{
    if (_imageCell == nil)
        _imageCell = [[NSImageCell alloc] initImageCell:image];
    else
        _imageCell.image = image;
}
- (NSInteger)rowSizeStyle { return _rowSizeStyle; }
- (void)setRowSizeStyle:(NSInteger)value
{
    _rowSizeStyle = (unsigned int)MAX(0, MIN(7, value));
}
- (double)imageSize
{
    switch (_rowSizeStyle) {
        case 1: return 16.0;
        case 2: return 32.0;
        case 3: return 48.0;
        default: return 16.0;
    }
}
- (NSRect)imageRectForBounds:(NSRect)bounds
{
    double size = self.imageSize;
    return NSMakeRect(bounds.origin.x, bounds.origin.y +
                      (bounds.size.height - size) / 2.0, size, size);
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    [self drawInteriorWithFrame:frame inView:view];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    if (self.image != nil)
        [_imageCell drawWithFrame:[self imageRectForBounds:frame] inView:view];
    NSRect text = frame;
    text.origin.x += self.imageSize + 4.0;
    text.size.width = fmax(0.0, text.size.width - self.imageSize - 4.0);
    [super drawInteriorWithFrame:text inView:view];
}

@end
