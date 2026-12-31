// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSEdgeInsets.h>
@interface NSOcclusionDetectionView : NSView {
@private
    NSEdgeInsets _regionOfInterestInsets;
    signed char _registeredForNotifications;
    id _context;
    signed char _ignoresWindowOcclusion, _roiIsUnoccluded;
    unsigned long long _lastUnoccludedValidationToken;
    signed char _clientThinksWeAreOccluded;
    long long _clientOcclusionReason;
    signed char _disableDetection;
}
@property signed char disableDetection, ignoresWindowOcclusion;
@property NSEdgeInsets regionOfInterestInsets;
@property (nonatomic, readonly) signed char isOccluded;
@property (nonatomic, readonly) long long occlusionReason;
+ (signed char)supportsEventShapeDetection;
+ (signed char)supportsSecureLayerValidation;
- (signed char)validateNoOcclusionSinceToken:(id)token;
@end
