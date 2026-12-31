// SPDX-License-Identifier: MIT
#import <AppKit/NSNavBannerButtonCell.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

@implementation NSNavBannerButtonCell
- (signed char)disabledWhenInactive { return _disabledWhenInactive; }
- (void)setDisabledWhenInactive:(signed char)value
{
    _disabledWhenInactive = value != 0;
    [self.controlView setNeedsDisplay:YES];
}
- (signed char)isEnabled
{
    NSView *controlView = (NSView *)self.controlView;
    if (_disabledWhenInactive && controlView.window != nil &&
        !controlView.window.isKeyWindow)
        return NO;
    return [super isEnabled];
}
- (void)_setupAttributes
{
    self.bordered = NO;
    self.transparent = YES;
}
- (instancetype)initTextCell:(NSString *)text
{
    self = [super initTextCell:text];
    if (self != nil) [self _setupAttributes];
    return self;
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self != nil) [self _setupAttributes];
    return self;
}
- (signed char)_acceptsFirstMouseForEvent:(id)event inView:(id)view
{
    (void)event; (void)view;
    return YES;
}
- (signed char)_needRedrawOnWindowChangedKeyState { return _disabledWhenInactive; }
@end
