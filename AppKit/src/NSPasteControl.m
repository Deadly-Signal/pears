// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteControl.h>

@implementation NSPasteControl
// TODO: Connect the native trusted paste XPC view and render its system UI.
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
@end
