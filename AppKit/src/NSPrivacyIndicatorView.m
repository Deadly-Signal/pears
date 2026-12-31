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
// TODO: Position the system privacy glyph after privacy-status integration.
- (void)layout { [super layout]; }
- (void)renewGState { [super renewGState]; }
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; }
@end
