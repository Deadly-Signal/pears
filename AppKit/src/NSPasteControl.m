// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteControl.h>

@implementation NSPasteControl
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        _displayMode = NSPasteControlDisplayModeDefault;
    return self;
}
- (instancetype)initWithDisplayMode:(NSPasteControlDisplayMode)mode
{
    self = [self initWithFrame:NSZeroRect];
    if (self != nil)
        self.displayMode = mode;
    return self;
}
- (NSPasteControlDisplayMode)displayMode
{
    return (NSPasteControlDisplayMode)_displayMode;
}
- (void)setDisplayMode:(NSPasteControlDisplayMode)mode
{
    if (mode < NSPasteControlDisplayModeDefault ||
        mode > NSPasteControlDisplayModeIconAndLabel)
        return;
    _displayMode = mode;
    [self setNeedsDisplay:YES];
}
// TODO: Connect the trusted paste XPC view; ordinary AppKit code cannot provide
// the system-authorized paste UI or its privacy prompt.
@end
