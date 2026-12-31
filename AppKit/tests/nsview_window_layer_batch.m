// SPDX-License-Identifier: MIT
// Exercise layer replacement and window titlebar/toolbar geometry coherence.
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

@interface LayerProbe : NSObject
@property (nonatomic, weak) id delegate;
@property (nonatomic) NSRect bounds;
@property (nonatomic) NSPoint position;
- (void)setDelegate:(id)delegate;
- (void)setBounds:(NSRect)bounds;
- (void)setPosition:(NSPoint)position;
@end

@implementation LayerProbe
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (void)setBounds:(NSRect)bounds { _bounds = bounds; }
- (void)setPosition:(NSPoint)position { _position = position; }
@end

int main(void)
{
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(3, 5, 40, 20)];
    LayerProbe *first = [[LayerProbe alloc] init];
    LayerProbe *second = [[LayerProbe alloc] init];
    [view setLayer:(CALayer *)first];
    [view setLayer:(CALayer *)second];
    if (first.delegate != nil || second.delegate != view ||
        second.bounds.size.width != 40 || second.bounds.size.height != 20 ||
        second.position.x != 3 || second.position.y != 5)
        return 1;
    [view setLayer:nil];
    if (second.delegate != nil)
        return 2;

    NSWindow *window = [[NSWindow alloc] init];
    window.titlebarAppearsTransparent = YES;
    window.titleVisibility = NSWindowTitleHidden;
    if (!window.titlebarAppearsTransparent ||
        window.titleVisibility != NSWindowTitleHidden)
        return 3;
    window.titlebarAppearsTransparent = NO;
    window.titleVisibility = NSWindowTitleVisible;
    return window.titlebarAppearsTransparent ||
        window.titleVisibility != NSWindowTitleVisible ? 4 : 0;
}
