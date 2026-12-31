// SPDX-License-Identifier: MIT
#import <AppKit/NSOcclusionDetectionView.h>
@implementation NSOcclusionDetectionView
+ (signed char)supportsEventShapeDetection { return NO; }
+ (signed char)supportsSecureLayerValidation { return NO; }
- (id)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
- (signed char)disableDetection { return _disableDetection; }
- (void)setDisableDetection:(signed char)value { _disableDetection = value != 0; }
- (signed char)ignoresWindowOcclusion { return _ignoresWindowOcclusion; }
- (void)setIgnoresWindowOcclusion:(signed char)value { _ignoresWindowOcclusion = value != 0; }
- (NSEdgeInsets)regionOfInterestInsets { return _regionOfInterestInsets; }
- (void)setRegionOfInterestInsets:(NSEdgeInsets)value { _regionOfInterestInsets = value; }
// TODO: Query the window-server secure-layer occlusion validation service.
- (signed char)isOccluded { return NO; }
- (long long)occlusionReason { return _clientOcclusionReason; }
- (signed char)validateNoOcclusionSinceToken:(id)token { (void)token; return !self.isOccluded; }
- (void)viewWillMoveToWindow:(NSWindow *)window { [super viewWillMoveToWindow:window]; }
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; }
- (void)dealloc { _context = nil; }
@end
