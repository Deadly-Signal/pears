// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>

@interface PearsToolbarSeparatorDrawingView : NSView
@end
@implementation PearsToolbarSeparatorDrawingView
- (void)drawRect:(NSRect)rect {
    (void)rect;
    [[NSColor grayColor] setFill];
    NSRectFill(NSMakeRect(NSMidX(self.bounds), NSMinY(self.bounds) + 4.0, 1.0,
                          MAX(0.0, NSHeight(self.bounds) - 8.0)));
}
@end

@implementation NSToolbarSeparatorItem
+ (NSString *)itemIdentifier { return @"NSToolbarSeparatorItem"; }
- (instancetype)init { return [self initWithItemIdentifier:[[self class] itemIdentifier]]; }
- (instancetype)initWithItemIdentifier:(NSString *)identifier {
    self = [super initWithItemIdentifier:identifier];
    if (self) { self.minSize = NSMakeSize(1.0, 0.0); self.maxSize = self.minSize; }
    return self;
}
- (NSView *)view {
    NSView *view = [super view];
    if (view == nil) {
        view = [[PearsToolbarSeparatorDrawingView alloc] initWithFrame:NSMakeRect(0, 0, 1, 24)];
        self.view = view;
    }
    return view;
}
@end
