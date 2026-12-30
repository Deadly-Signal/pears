// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSViewCornerConfiguration.h>

@interface PearsTestLayer : NSObject
@property (nonatomic, weak) id delegate;
@property (nonatomic) NSRect bounds;
@property (nonatomic) NSPoint position;
@property (nonatomic) double cornerRadius;
- (void)setDelegate:(id)delegate;
- (void)setBounds:(NSRect)bounds;
- (void)setPosition:(NSPoint)position;
- (void)setCornerRadius:(double)radius;
@end

@implementation PearsTestLayer
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (void)setBounds:(NSRect)bounds { _bounds = bounds; }
- (void)setPosition:(NSPoint)position { _position = position; }
- (void)setCornerRadius:(double)radius { _cornerRadius = radius; }
@end

int main(void)
{
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(4, 7, 20, 10)];
    PearsTestLayer *layer = [[PearsTestLayer alloc] init];
    [view setLayer:(CALayer *)layer];
    if (layer.delegate != view ||
        layer.bounds.size.width != 20 || layer.bounds.size.height != 10 ||
        layer.position.x != 4 || layer.position.y != 7)
        return 1;

    [view setCornerConfiguration:
        [NSViewCornerConfiguration configurationWithUniformRadius:
            [_NSCornerRadius fixedRadius:6]]];
    if (layer.cornerRadius != 6)
        return 1;

    [view setFrameSize:NSMakeSize(31, 18)];
    if (layer.bounds.size.width != 31 || layer.bounds.size.height != 18)
        return 1;
    [view renewGState];
    [view setWantsLayer:YES];
    if (!view.wantsLayer)
        return 1;
    [view setWantsLayer:NO];
    if (view.wantsLayer || view.layer != nil)
        return 1;
    return 0;
}
