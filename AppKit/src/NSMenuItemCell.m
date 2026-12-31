// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuItemCell.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@interface NSString (NSMenuItemCellDrawing)
- (NSSize)sizeWithAttributes:(NSDictionary *)attributes;
- (void)drawAtPoint:(NSPoint)point withAttributes:(NSDictionary *)attributes;
@end

static char NSMenuItemCellTagKey;

@implementation NSMenuItemCell
- (instancetype)init {
    self = [super initTextCell:@""];
    if (self != nil) {
        _micFlags.needsSizing = 1;
        _micFlags.needsDisplay = 1;
    }
    return self;
}
- (NSMenuItem *)menuItem { return _item; }
- (void)setMenuItem:(NSMenuItem *)item {
    if (_item == item) return;
    _item = item;
    self.title = item.attributedTitle.string ?: item.title ?: @"";
    self.image = item.image;
    self.state = (NSInteger)item.state;
    self.keyEquivalent = item.keyEquivalent ?: @"";
    _micFlags.needsSizing = 1;
    _micFlags.needsDisplay = 1;
}
- (signed char)needsSizing { return _micFlags.needsSizing; }
- (void)setNeedsSizing:(signed char)value { _micFlags.needsSizing = value != 0; }
- (signed char)needsDisplay { return _micFlags.needsDisplay; }
- (void)setNeedsDisplay:(signed char)value { _micFlags.needsDisplay = value != 0; }
- (long long)tag {
    NSNumber *number = objc_getAssociatedObject(self, &NSMenuItemCellTagKey);
    return number.longLongValue;
}
- (void)setTag:(long long)value {
    objc_setAssociatedObject(self, &NSMenuItemCellTagKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)titleWidth {
    NSString *title = _item.attributedTitle.string ?: _item.title ?: self.title;
    return [title sizeWithAttributes:@{@"NSFont": [NSFont systemFontOfSize:13.0]}].width;
}
- (double)imageWidth { return _item.image.size.width; }
- (double)stateImageWidth {
    NSImage *image = _item.state > 0 ? _item.onStateImage :
        (_item.state < 0 ? _item.mixedStateImage : _item.offStateImage);
    return image.size.width;
}
- (double)keyEquivalentWidth {
    return [_item.keyEquivalent sizeWithAttributes:@{
        @"NSFont": [NSFont systemFontOfSize:12.0]
    }].width;
}
- (void)calcSize {
    _micFlags.needsSizing = 0;
}
- (NSSize)cellSize {
    CGFloat width = self.titleWidth + 32.0 + self.keyEquivalentWidth;
    CGFloat height = MAX(22.0, [self.title sizeWithAttributes:@{
        @"NSFont": [NSFont systemFontOfSize:13.0]
    }].height + 8.0);
    width += MAX(self.imageWidth, self.stateImageWidth);
    return NSMakeSize(width, height);
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view {
    if (_item.separatorItem) {
        [[NSColor grayColor] set];
        NSRectFill(NSMakeRect(NSMinX(frame) + 6.0, NSMidY(frame),
                              MAX(0.0, NSWidth(frame) - 12.0), 1.0));
        _micFlags.needsDisplay = 0;
        return;
    }
    NSColor *color = _item.enabled ? [NSColor controlTextColor] :
                                      [NSColor disabledControlTextColor];
    NSString *title = _item.attributedTitle.string ?: _item.title ?: self.title;
    [color set];
    [title drawAtPoint:NSMakePoint(NSMinX(frame) + 26.0, NSMidY(frame) - 8.0)
        withAttributes:@{@"NSFont": [NSFont systemFontOfSize:13.0], @"NSColor": color}];
    NSImage *image = _item.image;
    if (image != nil)
        [image drawInRect:NSMakeRect(NSMinX(frame) + 5.0, NSMidY(frame) - 8.0, 16.0, 16.0)
                 fromRect:NSZeroRect operation:2 fraction:1.0];
    // TODO: Render key-equivalent glyphs and submenu indicators using the
    // native menu-column metrics rather than the compact fallback layout.
    _micFlags.needsDisplay = 0;
}
@end
