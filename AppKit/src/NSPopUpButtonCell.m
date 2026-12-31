// SPDX-License-Identifier: MIT
#import <AppKit/NSPopUpButtonCell.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSColor.h>
#import <CoreGraphics/CGContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@implementation NSPopUpButtonCell

- (instancetype)initTextCell:(NSString *)string pullsDown:(signed char)pullsDown
{
    self = [super initTextCell:string];
    if (self != nil) _pbcFlags.pullsDown = pullsDown != 0;
    return self;
}
- (NSMenu *)menu { return _popUpMenu; }
- (void)setMenu:(NSMenu *)menu { _popUpMenu = menu; [self synchronizeTitleAndSelectedItem]; }
- (NSArray *)itemArray { return self.menu.itemArray ?: @[]; }
- (NSInteger)numberOfItems { return (NSInteger)self.itemArray.count; }
- (NSMenuItem *)itemAtIndex:(NSInteger)index
{
    return index >= 0 && index < self.numberOfItems ?
        self.itemArray[(NSUInteger)index] : nil;
}
- (NSInteger)indexOfSelectedItem { return _selectedIndex; }
- (NSMenuItem *)selectedItem { return [self itemAtIndex:_selectedIndex]; }
- (NSString *)titleOfSelectedItem { return self.selectedItem.title; }
- (signed char)pullsDown { return _pbcFlags.pullsDown; }
- (void)setPullsDown:(signed char)value { _pbcFlags.pullsDown = value != 0; }
- (unsigned long long)preferredEdge { return _pbcFlags.preferredEdge; }
- (void)setPreferredEdge:(unsigned long long)value
{
    _pbcFlags.preferredEdge = (unsigned int)(value & 7U);
}
- (unsigned long long)arrowPosition { return _pbcFlags.arrowPosition; }
- (void)setArrowPosition:(unsigned long long)value
{
    _pbcFlags.arrowPosition = (unsigned int)(value & 3U);
}
- (void)selectItemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems) return;
    _selectedIndex = (int)index;
    NSMenuItem *item = self.itemArray[(NSUInteger)index];
    self.title = item.title ?: @"";
    self.image = item.image;
}
- (void)synchronizeTitleAndSelectedItem
{
    if (_selectedIndex >= self.numberOfItems)
        _selectedIndex = -1;
    if (_selectedIndex >= 0)
        [self selectItemAtIndex:_selectedIndex];
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    [super drawWithFrame:frame inView:view];
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL || self.numberOfItems == 0)
        return;
    CGFloat inset = fmin(10.0, fmax(4.0, frame.size.width * 0.08));
    CGFloat arrowX = self.arrowPosition == 0
        ? NSMinX(frame) + inset : NSMaxX(frame) - inset;
    CGFloat arrowY = NSMidY(frame);
    CGFloat direction = self.pullsDown ? 1.0 : -1.0;
    [[NSColor controlTextColor] setFill];
    CGContextMoveToPoint(context, arrowX - 3.0, arrowY - direction * 2.0);
    CGContextAddLineToPoint(context, arrowX + 3.0, arrowY - direction * 2.0);
    CGContextAddLineToPoint(context, arrowX, arrowY + direction * 2.0);
    CGContextClosePath(context);
    CGContextFillPath(context);
}
- (id)accessibilityRole { return @"AXPopUpButton"; }
- (id)accessibilityRoleAttribute { return @"AXPopUpButton"; }
- (id)accessibilityValue { return self.titleOfSelectedItem ?: @""; }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (NSArray *)accessibilityChildrenAttribute { return self.itemArray; }
- (NSArray *)accessibilitySelectedChildrenAttribute
{ return self.selectedItem == nil ? @[] : @[self.selectedItem]; }
- (id)accessibilityActionNames
{ return @[@"AXPress", @"AXIncrement", @"AXDecrement"]; }
- (BOOL)accessibilityPerformAction:(NSString *)action
{
    if ([action isEqualToString:@"AXPress"])
        return self.numberOfItems > 0;
    if (![action isEqualToString:@"AXIncrement"] &&
        ![action isEqualToString:@"AXDecrement"])
        return NO;
    NSInteger direction = [action isEqualToString:@"AXIncrement"] ? 1 : -1;
    for (NSInteger index = _selectedIndex + direction;
         index >= 0 && index < self.numberOfItems; index += direction) {
        NSMenuItem *item = [self itemAtIndex:index];
        if (item.enabled && !item.hidden && !item.separatorItem) {
            [self selectItemAtIndex:index];
            return YES;
        }
    }
    return NO;
}
@end
