// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuView.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static void *NSMenuViewMenuKey = &NSMenuViewMenuKey;
static void *NSMenuViewHighlightedItemKey = &NSMenuViewHighlightedItemKey;
static void *NSMenuViewItemFramesKey = &NSMenuViewItemFramesKey;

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

- (void)setHighlightedItem:(NSMenuItem *)item {
    NSMenu *menu = self.menu;
    if (item != nil && (menu == nil || [menu indexOfItem:item] == NSNotFound)) {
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
    NSArray<NSValue *> *frames =
        objc_getAssociatedObject(self, NSMenuViewItemFramesKey);
    for (NSUInteger index = 0; index < frames.count; index++) {
        NSRect frame = frames[index].rectValue;
        if (NSPointInRect(point, frame)) {
            return (NSInteger)index;
        }
    }
    return NSNotFound;
}

- (void)menuDidChange {
    NSMenu *menu = self.menu;
    NSMutableArray<NSValue *> *frames = [NSMutableArray array];
    CGFloat y = 0.0;
    for (NSInteger index = 0; menu != nil && index < menu.numberOfItems; index++) {
        NSMenuItem *item = [menu itemAtIndex:index];
        CGFloat height = item.separatorItem ? 9.0 : 22.0;
        [frames addObject:[NSValue valueWithRect:NSMakeRect(0.0, y,
                                                           self.bounds.size.width,
                                                           height)]];
        y += height;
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
    NSArray<NSValue *> *frames =
        objc_getAssociatedObject(self, NSMenuViewItemFramesKey);
    if ((NSUInteger)index < frames.count) {
        [self setNeedsDisplayInRect:frames[(NSUInteger)index].rectValue];
    }
}

- (void)setFrameSize:(NSSize)newSize {
    [super setFrameSize:newSize];
    [self menuDidChange];
}
@end
