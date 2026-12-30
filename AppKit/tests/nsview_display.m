// SPDX-License-Identifier: MIT
// Host/target fixture for the synchronous NSView drawing entry point.
#import <AppKit/NSView.h>

@interface DisplayProbeView : NSView {
    NSRect _lastDirtyRect;
    unsigned _drawCount;
}
@property (nonatomic, readonly) unsigned drawCount;
@property (nonatomic, readonly) NSRect lastDirtyRect;
@end

@implementation DisplayProbeView
- (unsigned)drawCount { return _drawCount; }
- (NSRect)lastDirtyRect { return _lastDirtyRect; }
- (void)drawRect:(NSRect)dirtyRect
{
    _lastDirtyRect = dirtyRect;
    _drawCount++;
}
@end

int main(void)
{
    DisplayProbeView *view = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(7, 11, 320, 180)];
    [view display];
    NSRect dirty = view.lastDirtyRect;
    if (view.drawCount != 1 || dirty.origin.x != 0 || dirty.origin.y != 0 ||
        dirty.size.width != 320 || dirty.size.height != 180)
        return 1;
    [view setFrameOrigin:NSMakePoint(20, 30)];
    if (view.drawCount != 2)
        return 1;
    NSRect moved = view.lastDirtyRect;
    if (moved.origin.x != 0 || moved.origin.y != 0 ||
        moved.size.width != 320 || moved.size.height != 180)
        return 1;
    [view setFrameOrigin:NSMakePoint(20, 30)];
    return view.drawCount == 2 ? 0 : 1;
}
