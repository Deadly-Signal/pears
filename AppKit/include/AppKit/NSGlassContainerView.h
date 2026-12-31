// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSGlassEffectContainerView.h>

@interface NSGlassContainerView : NSGlassEffectContainerView
@property (nonatomic) double smoothness;
- (instancetype)initWithFrame:(NSRect)frame;
@end
