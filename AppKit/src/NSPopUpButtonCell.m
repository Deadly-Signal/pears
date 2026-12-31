// SPDX-License-Identifier: MIT
#import <AppKit/NSPopUpButtonCell.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSGraphics.h>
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
}

// TODO: Add menu tracking/validation and Tahoe arrow rendering when the menu
// tracking backend is available.
@end
