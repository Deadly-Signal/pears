// SPDX-License-Identifier: MIT
#import <AppKit/NSDockTile.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSDockTileDisplayGenerationKey;

@implementation NSDockTile
- (instancetype)initWithOwner:(id)owner
{
    self = [super init];
    if (self != nil) {
        _owner = owner;
        _dockTileSize = NSMakeSize(128.0, 128.0);
    }
    return self;
}
- (id)owner { return _owner; }
- (NSSize)size
{
    // Standalone builds have no Dock connection; use the ABI-compatible tile
    // size initialized here unless an owning implementation supplied one.
    NSSize size = _dockTileSize;
    if (size.width <= 0.0 || size.height <= 0.0)
        size = NSMakeSize(128.0, 128.0);
    return size;
}
- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (_contentView == view)
        return;
    _contentView = view;
    [self display];
}
- (signed char)showsApplicationBadge { return _dFlags.showsAppBadge != 0; }
- (void)setShowsApplicationBadge:(signed char)value
{
    _dFlags.showsAppBadge = value != 0;
    [self display];
}
- (NSString *)badgeLabel { return _badgeLabel; }
- (void)setBadgeLabel:(NSString *)label
{
    _badgeLabel = [label copy];
    [self display];
}
- (void)display
{
    // Without Dock transport, keep invalidation observable by local content
    // views and advance a generation for consumers that track display changes.
    NSUInteger generation = [objc_getAssociatedObject(self, &NSDockTileDisplayGenerationKey) unsignedIntegerValue];
    objc_setAssociatedObject(self, &NSDockTileDisplayGenerationKey, @(generation + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([_contentView respondsToSelector:@selector(setNeedsDisplay:)])
        [_contentView setNeedsDisplay:YES];
}
@end
