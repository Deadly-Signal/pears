// SPDX-License-Identifier: MIT
#import <AppKit/NSPrivacyIndicatorView.h>
#import <math.h>
@implementation NSPrivacyIndicatorView
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (long long)type { return _type; }
- (void)setType:(long long)value { if (_type != value) { _type = value; [self setNeedsLayout:YES]; [self setNeedsDisplay:YES]; } }
- (double)requiredWidth { return _requiredWidth; }
- (void)setRequiredWidth:(double)value
{
    if (!isfinite(value))
        return;
    double width = value < 0.0 ? 0.0 : value;
    if (_requiredWidth == width)
        return;
    _requiredWidth = width;
    [self setNeedsLayout:YES];
}
- (void)layout
{
    // requiredWidth is a layout hint; without the system privacy-status
    // provider, preserve the caller's frame and avoid inventing a glyph.
    // TODO: Position the glyph when the system privacy-status provider is exported.
    [super layout];
}
- (void)renewGState { [super renewGState]; }
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; }
@end
