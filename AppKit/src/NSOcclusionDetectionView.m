// SPDX-License-Identifier: MIT
#import <AppKit/NSOcclusionDetectionView.h>
@implementation NSOcclusionDetectionView
+ (signed char)supportsEventShapeDetection { return NO; }
+ (signed char)supportsSecureLayerValidation { return NO; }
- (id)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
- (signed char)disableDetection { return _disableDetection; }
- (void)setDisableDetection:(signed char)value
{
    signed char disabled = value != 0;
    if (_disableDetection == disabled)
        return;
    _disableDetection = disabled;
    [self setNeedsDisplay:YES];
}
- (signed char)ignoresWindowOcclusion { return _ignoresWindowOcclusion; }
- (void)setIgnoresWindowOcclusion:(signed char)value
{
    signed char ignores = value != 0;
    if (_ignoresWindowOcclusion == ignores)
        return;
    _ignoresWindowOcclusion = ignores;
    [self setNeedsDisplay:YES];
}
- (NSEdgeInsets)regionOfInterestInsets { return _regionOfInterestInsets; }
- (void)setRegionOfInterestInsets:(NSEdgeInsets)value
{
    _regionOfInterestInsets = value;
    [self setNeedsDisplay:YES];
}
// TODO: Query WindowServer when secure-layer occlusion validation is exported.
- (signed char)isOccluded { return NO; }
- (long long)occlusionReason { return _clientOcclusionReason; }
- (signed char)validateNoOcclusionSinceToken:(id)token { (void)token; return !self.isOccluded; }
- (void)viewWillMoveToWindow:(NSWindow *)window { [super viewWillMoveToWindow:window]; }
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; }
- (void)dealloc { _context = nil; }
@end
