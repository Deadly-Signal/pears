// SPDX-License-Identifier: MIT

#import <AppKit/NSSeparatorToolbarItem.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSView.h>

@implementation NSTrackingSeparatorToolbarItem
- (CGFloat)dividerWidth { return 1.0; }
- (long long)dividerIndex { return 0; }
- (void)setDividerIndex:(long long)index { (void)index; }
- (id)splitView { return nil; }
- (void)setSplitView:(id)view { (void)view; }
@end

@implementation NSSeparatorToolbarItem
+ (instancetype)separatorToolbarItemWithIdentifier:(NSString *)identifier
                                trackingSplitView:(id)view
                                      dividerIndex:(long long)index {
    NSSeparatorToolbarItem *item = [[self alloc] initWithItemIdentifier:identifier];
    item.splitView = view;
    item.dividerIndex = index;
    return item;
}
- (CGFloat)separatorThickness {
    return self.dividerWidth;
}
- (void)drawRect:(NSRect)rect {
    (void)rect;
    NSView *view = self.view;
    if (view == nil) return;
    [[NSColor grayColor] set];
    NSRectFill(NSMakeRect(NSMidX(view.bounds), NSMinY(view.bounds), 1.0,
                          NSHeight(view.bounds)));
}
// TODO: Implement split-view observation and full-height tracking once the
// split-view divider notification contract is available.
@end
