// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>

@interface NSWindowSnappingPrefsViewController : NSViewController
@property signed char shouldLogSnapping, shouldLogSnapVelocity;
@property double snapDistance, magneticSnapDistance, snapVelocity, unsnapVelocity;
@property double unsnapDistance, unsnapDistanceMin, unsnapDistanceMax, unsnapDistanceMaxAnglePoint, resnapDistance;
@property signed char shouldProvideHapticFeedback, shouldProvideSoundFeedback, shouldProvideVisualFeedback;
@property signed char enableSnapping, showSnapTargets, flashSnappedToWindow, allowWindowDocking;
@property signed char smoothWindowMovement, instantUnsnap, onlySnapWhenApproaching, smoothWindowWithAnimation;
@property double gapBetweenWindows;
@property signed char onlySmoothAnimateWhenNotInTheWindow, snapToObscuredWindowEdges;
- (void)resetToDefaults:(id)defaults;
- (id)propertiesAsDictionary;
@end
