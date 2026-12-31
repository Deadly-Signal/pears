// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuView.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSValue.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@interface NSMenu (NSMenuViewSelectionDispatch)
- (void)performActionForItemAtIndex:(NSInteger)index;
@end

static void *NSMenuViewMenuKey = &NSMenuViewMenuKey;
static void *NSMenuViewHighlightedItemKey = &NSMenuViewHighlightedItemKey;
static void *NSMenuViewItemFramesKey = &NSMenuViewItemFramesKey;
static void *NSMenuViewHorizontalKey = &NSMenuViewHorizontalKey;
static void *NSMenuViewPressedItemKey = &NSMenuViewPressedItemKey;

@interface NSString (PearsMenuTextDrawing)
- (NSSize)sizeWithAttributes:(NSDictionary *)attributes;
- (void)drawAtPoint:(NSPoint)point withAttributes:(NSDictionary *)attributes;
@end

static CGFloat NSMenuViewTextWidth(NSString *text, NSFont *font)
{
    if (text.length == 0)
        return 0.0;
    return [text sizeWithAttributes:@{ @"NSFont": font }].width;
}

@implementation NSMenuView

- (instancetype)initWithFrame:(NSRect)frame menu:(NSMenu *)menu {
    self = [super initWithFrame:frame];
    if (self != nil) {
        objc_setAssociatedObject(self, NSMenuViewMenuKey, menu,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self menuDidChange];
    }
    return self;
}

- (NSMenu *)menu {
    return objc_getAssociatedObject(self, NSMenuViewMenuKey);
}

- (NSMenuItem *)highlightedItem {
    return objc_getAssociatedObject(self, NSMenuViewHighlightedItemKey);
}

- (BOOL)isHorizontal {
    return [objc_getAssociatedObject(self, NSMenuViewHorizontalKey) boolValue];
}

- (void)setHorizontal:(BOOL)horizontal {
    if (self.horizontal == horizontal) {
        return;
    }
    objc_setAssociatedObject(self, NSMenuViewHorizontalKey, @(horizontal),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self menuDidChange];
}

- (void)setHighlightedItem:(NSMenuItem *)item {
    NSMenu *menu = self.menu;
    if (item != nil && (menu == nil || [menu indexOfItem:item] < 0 ||
        item.hidden || !item.enabled || item.separatorItem)) {
        item = nil;
    }
    objc_setAssociatedObject(self, NSMenuViewHighlightedItemKey, item,
                             OBJC_ASSOCIATION_ASSIGN);
    [self setNeedsDisplay:YES];
}

- (NSMenuItem *)itemAtIndex:(NSInteger)index {
    NSMenu *menu = self.menu;
    if (menu == nil || index < 0 || index >= menu.numberOfItems) {
        return nil;
    }
    return [menu itemAtIndex:index];
}

- (NSInteger)indexOfItemAtPoint:(NSPoint)point {
    NSMenu *menu = self.menu;
    NSArray<NSValue *> *frames =
        objc_getAssociatedObject(self, NSMenuViewItemFramesKey);
    for (NSUInteger index = 0; index < frames.count; index++) {
        NSRect frame = frames[index].rectValue;
        NSMenuItem *item = index < (NSUInteger)menu.numberOfItems
                               ? [menu itemAtIndex:(NSInteger)index]
                               : nil;
        if (item != nil && !item.hidden && !item.separatorItem &&
            NSPointInRect(point, frame)) {
            return (NSInteger)index;
        }
    }
    return NSNotFound;
}

- (void)menuDidChange {
    NSMenu *menu = self.menu;
    NSMutableArray<NSValue *> *frames = [NSMutableArray array];
    BOOL horizontal = self.horizontal;
    CGFloat offset = 0.0;
    for (NSInteger index = 0; menu != nil && index < menu.numberOfItems; index++) {
        NSMenuItem *item = [menu itemAtIndex:index];
        NSFont *font = [NSFont systemFontOfSize:13.0];
        NSString *title = item.attributedTitle != nil
            ? item.attributedTitle.string : item.title;
        CGFloat titleHeight = [title sizeWithAttributes:@{@"NSFont": font}].height;
        CGFloat extent = item.separatorItem ? 8.0 : MAX(22.0, titleHeight + 8.0);
        if (!horizontal && !item.separatorItem && item.subtitle.length > 0) {
            NSFont *subtitleFont = [NSFont systemFontOfSize:10.0];
            CGFloat subtitleHeight = [item.subtitle
                sizeWithAttributes:@{@"NSFont": subtitleFont}].height;
            extent = MAX(34.0, titleHeight + subtitleHeight + 10.0);
        }
        CGFloat width = extent;
        if (horizontal && !item.separatorItem) {
            NSFont *subtitleFont = [NSFont systemFontOfSize:10.0];
            CGFloat labelWidth = MAX(NSMenuViewTextWidth(title, font),
                NSMenuViewTextWidth(item.subtitle, subtitleFont));
            CGFloat shortcutWidth = NSMenuViewTextWidth(item.keyEquivalent, font);
            width = MAX(72.0, labelWidth + 42.0 +
                (shortcutWidth > 0.0 ? shortcutWidth + 18.0 : 0.0) +
                (item.hasSubmenu ? 18.0 : 0.0) +
                MAX(0, item.indentationLevel) * 12.0);
        }
        NSRect frame = horizontal
                           ? NSMakeRect(offset, 0.0, width, self.bounds.size.height)
                           : NSMakeRect(0.0, offset, self.bounds.size.width, extent);
        [frames addObject:[NSValue valueWithRect:frame]];
        offset += horizontal ? width : extent;
    }
    objc_setAssociatedObject(self, NSMenuViewItemFramesKey, frames,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.highlightedItem != nil && [menu indexOfItem:self.highlightedItem] == NSNotFound) {
        self.highlightedItem = nil;
    }
    [self setNeedsDisplay:YES];
}

- (void)itemChanged:(NSMenuItem *)item {
    NSInteger index = [self.menu indexOfItem:item];
    if (index != NSNotFound) {
        [self itemChanged:item atIndex:index];
    }
}

- (void)itemChanged:(NSMenuItem *)item atIndex:(NSInteger)index {
    if (index < 0 || [self itemAtIndex:index] != item) {
        [self menuDidChange];
        return;
    }
    // Item changes can alter row height, title truncation, shortcut columns,
    // or whether the row participates in hit testing; rebuild the layout.
    [self menuDidChange];
}

- (BOOL)isFlipped {
    return YES;
}

- (NSView *)hitTest:(NSPoint)point {
    return NSPointInRect(point, self.bounds) ? self : nil;
}

- (void)drawRect:(NSRect)dirtyRect {
    NSArray<NSValue *> *frames =
        objc_getAssociatedObject(self, NSMenuViewItemFramesKey);
    [[NSColor windowBackgroundColor] set];
    NSRectFill(self.bounds);
    for (NSUInteger index = 0; index < frames.count; index++) {
        NSMenuItem *item = [self itemAtIndex:(NSInteger)index];
        if (item == nil || item.hidden)
            continue;
        NSRect row = frames[index].rectValue;
        if (!NSIntersectsRect(row, dirtyRect))
            continue;
        if (item.separatorItem) {
            [[NSColor grayColor] set];
            NSRectFill(NSMakeRect(NSMinX(row) + 6.0, NSMidY(row),
                                  MAX(0.0, NSWidth(row) - 12.0), 1.0));
            continue;
        }
        if (item == self.highlightedItem) {
            [[NSColor selectedControlColor] set];
            NSRectFill(NSInsetRect(row, 1.0, 0.0));
        }
        NSColor *color = item.enabled ? [NSColor controlTextColor] :
                                         [NSColor disabledControlTextColor];
        [color set];
        NSFont *font = [NSFont systemFontOfSize:13.0];
        NSImage *stateImage = item.state > 0 ? item.onStateImage :
            (item.state < 0 ? item.mixedStateImage : item.offStateImage);
        NSImage *leadingImage = stateImage ?: item.image;
        CGFloat leadingX = NSMinX(row) + 7.0 + MAX(0, item.indentationLevel) * 12.0;
        if (leadingImage != nil) {
            NSSize imageSize = leadingImage.size;
            CGFloat scale = MIN(16.0 / MAX(1.0, imageSize.width),
                                16.0 / MAX(1.0, imageSize.height));
            NSRect imageRect = NSMakeRect(leadingX, NSMidY(row) - MIN(16.0,
                imageSize.height * scale) * 0.5, MIN(16.0, imageSize.width * scale),
                MIN(16.0, imageSize.height * scale));
            [leadingImage drawInRect:imageRect fromRect:NSZeroRect
                           operation:2 fraction:1.0];
        } else if (item.state != 0) {
            NSString *mark = item.state < 0 ? @"–" : @"✓";
            [mark drawAtPoint:NSMakePoint(leadingX + 3.0, NSMidY(row) - 8.0)
                withAttributes:@{ @"NSFont": font, @"NSColor": color }];
        }
        NSString *title = item.attributedTitle != nil
            ? item.attributedTitle.string : item.title;
        title = title ?: @"";
        NSSize titleSize = [title sizeWithAttributes:@{
            @"NSFont": font, @"NSColor": color
        }];
        CGFloat titleX = MAX(NSMinX(row) + 28.0, leadingX + 22.0);
        NSString *shownKey = item.keyEquivalent ?: @"";
        if (item.keyEquivalentModifierMask & NSEventModifierFlagCommand)
            shownKey = [NSString stringWithFormat:@"⌘%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagOption)
            shownKey = [NSString stringWithFormat:@"⌥%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagShift)
            shownKey = [NSString stringWithFormat:@"⇧%@", shownKey];
        if (item.keyEquivalentModifierMask & NSEventModifierFlagControl)
            shownKey = [NSString stringWithFormat:@"⌃%@", shownKey];
        CGFloat shortcutWidth = item.keyEquivalent.length > 0 ?
            [shownKey sizeWithAttributes:@{ @"NSFont": font }].width + 34.0 : 0.0;
        CGFloat available = MAX(0.0, NSMaxX(row) - titleX -
            (item.hasSubmenu ? 20.0 : 8.0) - shortcutWidth);
        NSString *visibleTitle = title;
        if (titleSize.width > available && available > 12.0) {
            while (visibleTitle.length > 1 &&
                   [[visibleTitle stringByAppendingString:@"…"] sizeWithAttributes:@{
                       @"NSFont": font
                   }].width > available)
                visibleTitle = [visibleTitle substringToIndex:visibleTitle.length - 1];
            visibleTitle = [visibleTitle stringByAppendingString:@"…"];
        }
        [visibleTitle drawAtPoint:NSMakePoint(titleX,
            NSMidY(row) - titleSize.height * 0.5) withAttributes:@{
                @"NSFont": font, @"NSColor": color
            }];
        if (item.subtitle.length > 0) {
            NSFont *subtitleFont = [NSFont systemFontOfSize:10.0];
            [item.subtitle drawAtPoint:NSMakePoint(titleX, NSMaxY(row) - 14.0)
                withAttributes:@{ @"NSFont": subtitleFont, @"NSColor": color }];
        }
        if (item.keyEquivalent.length > 0) {
            [shownKey drawAtPoint:NSMakePoint(NSMaxX(row) -
                shortcutWidth + 8.0, NSMidY(row) - 8.0) withAttributes:@{
                    @"NSFont": font, @"NSColor": color
                }];
        }
        if (item.hasSubmenu) {
            NSString *arrow = self.userInterfaceLayoutDirection == 1 ? @"‹" : @"›";
            NSSize arrowSize = [arrow sizeWithAttributes:@{
                @"NSFont": font, @"NSColor": color
            }];
            [arrow drawAtPoint:NSMakePoint(NSMaxX(row) - arrowSize.width - 8.0,
                NSMidY(row) - arrowSize.height * 0.5) withAttributes:@{
                    @"NSFont": font, @"NSColor": color
                }];
        }
    }
}

- (void)updateHighlightAtPoint:(NSPoint)point {
    NSInteger index = [self indexOfItemAtPoint:point];
    NSMenuItem *item = index == NSNotFound ? nil : [self itemAtIndex:index];
    if (item != nil && (!item.enabled || item.hidden || item.separatorItem))
        item = nil;
    self.highlightedItem = item;
}

- (void)mouseMoved:(NSEvent *)event {
    [self updateHighlightAtPoint:[self convertPoint:event.locationInWindow fromView:nil]];
}

- (void)mouseEntered:(NSEvent *)event {
    [self mouseMoved:event];
}

- (void)mouseDown:(NSEvent *)event {
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    [self updateHighlightAtPoint:point];
    objc_setAssociatedObject(self, NSMenuViewPressedItemKey, self.highlightedItem,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)mouseDragged:(NSEvent *)event {
    [self mouseMoved:event];
}

- (void)mouseUp:(NSEvent *)event {
    [self mouseMoved:event];
    NSMenuItem *pressed = objc_getAssociatedObject(self, NSMenuViewPressedItemKey);
    objc_setAssociatedObject(self, NSMenuViewPressedItemKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMenuItem *item = self.highlightedItem;
    NSMenu *menu = self.menu;
    if (item == nil || item != pressed || [menu indexOfItem:item] < 0) {
        self.highlightedItem = nil;
        return;
    }
    [menu performActionForItemAtIndex:[menu indexOfItem:item]];
}

- (void)setFrameSize:(NSSize)newSize {
    [super setFrameSize:newSize];
    [self menuDidChange];
}
@end
