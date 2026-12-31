// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarFlexibleSpace.h>
@implementation _NSToolbarFlexibleSpace
- (instancetype)initWithSize:(NSSize)size forSpaceItem:(NSToolbarFlexibleSpaceItem *)item {
    self = [super initWithFrame:NSMakeRect(0.0, 0.0, size.width, size.height)];
    if (self) _spaceItem = item;
    return self;
}
- (NSToolbarFlexibleSpaceItem *)spaceItem { return _spaceItem; }
- (void)setSpaceItem:(NSToolbarFlexibleSpaceItem *)item { _spaceItem = item; }
- (signed char)inPalette { return _inPalette; }
- (void)setInPalette:(signed char)value { _inPalette = value; [self setNeedsDisplay:YES]; }
- (unsigned long long)controlSize { return _controlSize; }
- (void)setControlSize:(unsigned long long)value { _controlSize = value; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect { (void)rect; }
@end
