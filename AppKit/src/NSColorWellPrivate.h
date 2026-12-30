// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColorWell.h>

@interface NSColorWell (PearsPanelSynchronization)
+ (void)colorPanelColorChanged:(id)sender;
+ (void)_deactivateAllColorWells;
+ (void)_updateSharedPanelShowsAlpha;
@end
