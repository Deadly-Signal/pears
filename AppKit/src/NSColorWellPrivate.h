// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColorWell.h>

@interface NSColorWell (PearsPanelSynchronization)
+ (void)colorPanelColorChanged:(id)sender;
+ (void)_deactivateAllColorWells;
+ (void)_updateSharedPanelShowsAlpha;
- (void)_takeColorFromAndSendActionIfContinuous:(id)sender;
- (id)_takeColorFrom:(id)sender andSendAction:(signed char)sendAction;
- (id)_takeColorFromDoAction:(id)sender;
@end
